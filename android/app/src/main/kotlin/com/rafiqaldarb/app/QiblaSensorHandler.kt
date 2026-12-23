package com.rafiqaldarb.app

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import android.view.Surface
import android.view.WindowManager
import io.flutter.plugin.common.EventChannel
import kotlin.math.min
import kotlin.math.sqrt

/**
 * تيار مستشعرات القبلة عبر EventChannel:
 * - TYPE_ROTATION_VECTOR ثم TYPE_GEOMAGNETIC_ROTATION_VECTOR ثم دمج التسارع والمغناطيسية.
 * - قراءة شدة المجال المغناطيسي من TYPE_MAGNETIC_FIELD بوحدة µT.
 * - تصحيح الشمال المغناطيسي إلى الحقيقي عبر GeomagneticField.
 * - إلغاء التسجيل وتحرير الموارد عند إلغاء الاشتراك.
 */
class QiblaSensorHandler(private val context: Context) :
    EventChannel.StreamHandler,
    SensorEventListener {

    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private var eventSink: EventChannel.EventSink? = null
    private var mode: Int = MODE_NONE

    private var magnetometerRegistered = false
    private var hasMagnetometerAccuracy = false
    private var magnetometerAccuracy: Int = SensorManager.SENSOR_STATUS_UNRELIABLE
    private var hasAccelerometerAccuracy = false
    private var accelerometerAccuracy: Int = SensorManager.SENSOR_STATUS_UNRELIABLE

    private var accelerometerValues: FloatArray? = null
    private var magnetometerValues: FloatArray? = null
    private var latestHeading: Double? = null
    private var latestMagneticField: Double? = null
    private var latestPitch: Double? = null
    private var latestRoll: Double? = null
    private var latestAccuracy: Int = SensorManager.SENSOR_STATUS_UNRELIABLE

    private var latitude: Double? = null
    private var longitude: Double? = null
    private var cachedDeclinationLatitude: Double? = null
    private var cachedDeclinationLongitude: Double? = null
    private var cachedDeclinationTimestamp: Long = 0L
    private var cachedDeclination: Double = 0.0

    fun setLocation(latitude: Double, longitude: Double) {
        if (!latitude.isFinite() || !longitude.isFinite()) {
            return
        }
        if (latitude < -90.0 || latitude > 90.0) {
            return
        }
        if (longitude < -180.0 || longitude > 180.0) {
            return
        }
        this.latitude = latitude
        this.longitude = longitude
        cachedDeclinationLatitude = null
        cachedDeclinationLongitude = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        unregisterSensors()
        eventSink = events
        startSensors()
    }

    override fun onCancel(arguments: Any?) {
        unregisterSensors()
        eventSink = null
    }

    fun dispose() {
        onCancel(null)
        mainHandler.removeCallbacksAndMessages(null)
    }

    private fun startSensors() {
        val manager = sensorManager
        if (manager == null) {
            emitReading(
                available = false,
                heading = null,
                magneticField = null,
                accuracy = SensorManager.SENSOR_STATUS_UNRELIABLE,
                sensorName = SENSOR_UNAVAILABLE,
            )
            return
        }

        val rotationVector = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val geomagneticRotationVector =
            manager.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        val accelerometer = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magnetometer = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        when {
            rotationVector != null && register(rotationVector) -> {
                mode = MODE_ROTATION_VECTOR
            }

            geomagneticRotationVector != null && register(geomagneticRotationVector) -> {
                mode = MODE_GEOMAGNETIC_ROTATION_VECTOR
            }

            accelerometer != null &&
                magnetometer != null &&
                register(accelerometer) &&
                register(magnetometer) -> {
                mode = MODE_ACCELEROMETER_MAGNETOMETER
                magnetometerRegistered = true
            }

            else -> {
                // لا يوجد مستشعر اتجاه صالح؛ نكتفي بقراءة المجال إن توفرت.
                unregisterSensors()
                if (magnetometer != null && register(magnetometer)) {
                    mode = MODE_MAGNETOMETER_ONLY
                    magnetometerRegistered = true
                } else {
                    emitReading(
                        available = false,
                        heading = null,
                        magneticField = null,
                        accuracy = SensorManager.SENSOR_STATUS_UNRELIABLE,
                        sensorName = SENSOR_UNAVAILABLE,
                    )
                    return
                }
            }
        }

        // مستشعر المجال المغناطيسي مطلوب دائمًا لقراءة شدة المجال بوحدة µT.
        if (!magnetometerRegistered &&
            magnetometer != null &&
            mode != MODE_MAGNETOMETER_ONLY
        ) {
            if (register(magnetometer)) {
                magnetometerRegistered = true
            }
        }

        val orientationAvailable = mode == MODE_ROTATION_VECTOR ||
            mode == MODE_GEOMAGNETIC_ROTATION_VECTOR ||
            mode == MODE_ACCELEROMETER_MAGNETOMETER
        emitReading(
            available = orientationAvailable,
            heading = null,
            magneticField = null,
            accuracy = SensorManager.SENSOR_STATUS_UNRELIABLE,
            sensorName = currentSensorName(),
        )
    }

    private fun register(sensor: Sensor): Boolean {
        val manager = sensorManager ?: return false
        val success = try {
            manager.registerListener(
                this,
                sensor,
                SensorManager.SENSOR_DELAY_UI,
                mainHandler,
            )
        } catch (error: RuntimeException) {
            false
        }
        return success
    }

    private fun unregisterSensors() {
        val manager = sensorManager
        if (manager != null) {
            try {
                manager.unregisterListener(this)
            } catch (_: RuntimeException) {
                // تجاهل أخطاء إلغاء التسجيل أثناء الإغلاق.
            }
        }
        mode = MODE_NONE
        magnetometerRegistered = false
        hasMagnetometerAccuracy = false
        magnetometerAccuracy = SensorManager.SENSOR_STATUS_UNRELIABLE
        hasAccelerometerAccuracy = false
        accelerometerAccuracy = SensorManager.SENSOR_STATUS_UNRELIABLE
        accelerometerValues = null
        magnetometerValues = null
        latestHeading = null
        latestMagneticField = null
        latestPitch = null
        latestRoll = null
        latestAccuracy = SensorManager.SENSOR_STATUS_UNRELIABLE
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) {
            return
        }
        val values = event.values
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR,
            Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR -> handleRotationVector(values, event.accuracy)

            Sensor.TYPE_MAGNETIC_FIELD -> handleMagneticField(values, event.accuracy)

            Sensor.TYPE_ACCELEROMETER -> handleAccelerometer(values, event.accuracy)
        }
    }

    private fun handleRotationVector(values: FloatArray, accuracy: Int) {
        if (mode != MODE_ROTATION_VECTOR &&
            mode != MODE_GEOMAGNETIC_ROTATION_VECTOR
        ) {
            return
        }
        if (values.size < 3) {
            return
        }
        val rotationMatrix = FloatArray(9)
        try {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, values)
        } catch (_: RuntimeException) {
            return
        }
        val orientation = orientationFromRotationMatrix(rotationMatrix) ?: return
        latestHeading = orientation.heading
        latestPitch = orientation.pitch
        latestRoll = orientation.roll
        latestAccuracy = accuracy
        emitReading(
            available = true,
            heading = latestHeading,
            magneticField = latestMagneticField,
            accuracy = latestAccuracy,
            sensorName = currentSensorName(),
            pitch = latestPitch,
            roll = latestRoll,
        )
    }

    private fun handleMagneticField(values: FloatArray, accuracy: Int) {
        if (values.size >= 3) {
            val magnitude = sqrt(
                values[0].toDouble() * values[0].toDouble() +
                    values[1].toDouble() * values[1].toDouble() +
                    values[2].toDouble() * values[2].toDouble(),
            )
            latestMagneticField = if (magnitude.isFinite()) magnitude else null
        }
        magnetometerAccuracy = accuracy
        hasMagnetometerAccuracy = true

        when (mode) {
            MODE_ACCELEROMETER_MAGNETOMETER -> {
                if (values.size >= 3) {
                    magnetometerValues = floatArrayOf(values[0], values[1], values[2])
                }
                computeFromAccelerometerAndMagnetometer()
            }

            MODE_MAGNETOMETER_ONLY -> {
                emitReading(
                    available = false,
                    heading = null,
                    magneticField = latestMagneticField,
                    accuracy = accuracy,
                    sensorName = SENSOR_UNAVAILABLE,
                )
            }

            MODE_ROTATION_VECTOR,
            MODE_GEOMAGNETIC_ROTATION_VECTOR -> {
                // تحديث شدة المجال المعروضة دون انتظار قراءة الاتجاه التالية.
                emitReading(
                    available = true,
                    heading = latestHeading,
                    magneticField = latestMagneticField,
                    accuracy = latestAccuracy,
                    sensorName = currentSensorName(),
                    pitch = latestPitch,
                    roll = latestRoll,
                )
            }
        }
    }

    private fun handleAccelerometer(values: FloatArray, accuracy: Int) {
        if (mode != MODE_ACCELEROMETER_MAGNETOMETER) {
            return
        }
        accelerometerAccuracy = accuracy
        hasAccelerometerAccuracy = true
        if (values.size >= 3) {
            accelerometerValues = floatArrayOf(values[0], values[1], values[2])
        }
        computeFromAccelerometerAndMagnetometer()
    }

    private fun computeFromAccelerometerAndMagnetometer() {
        if (mode != MODE_ACCELEROMETER_MAGNETOMETER) {
            return
        }
        val gravity = accelerometerValues ?: return
        val geomagnetic = magnetometerValues ?: return
        val rotationMatrix = FloatArray(9)
        val inclinationMatrix = FloatArray(9)
        val success = try {
            SensorManager.getRotationMatrix(
                rotationMatrix,
                inclinationMatrix,
                gravity,
                geomagnetic,
            )
        } catch (_: RuntimeException) {
            false
        }
        if (!success) {
            return
        }
        val orientation = orientationFromRotationMatrix(rotationMatrix) ?: return
        latestHeading = orientation.heading
        latestPitch = orientation.pitch
        latestRoll = orientation.roll
        val accuracy = if (hasAccelerometerAccuracy && hasMagnetometerAccuracy) {
            min(accelerometerAccuracy, magnetometerAccuracy)
        } else {
            SensorManager.SENSOR_STATUS_UNRELIABLE
        }
        latestAccuracy = accuracy
        emitReading(
            available = true,
            heading = latestHeading,
            magneticField = latestMagneticField,
            accuracy = accuracy,
            sensorName = currentSensorName(),
            pitch = latestPitch,
            roll = latestRoll,
        )
    }

    private data class DeviceOrientation(
        val heading: Double,
        val pitch: Double,
        val roll: Double,
    )

    private fun orientationFromRotationMatrix(
        rotationMatrix: FloatArray,
    ): DeviceOrientation? {
        val adjustedMatrix = adjustForDisplayRotation(rotationMatrix)
        val orientation = FloatArray(3)
        val success = try {
            SensorManager.getOrientation(adjustedMatrix, orientation)
            true
        } catch (_: RuntimeException) {
            false
        }
        if (!success) {
            return null
        }
        val magneticHeading =
            normalizeDegrees(Math.toDegrees(orientation[0].toDouble()))
        val trueHeading = normalizeDegrees(magneticHeading + currentDeclinationDegrees())
        val pitch = Math.toDegrees(orientation[1].toDouble())
        val roll = Math.toDegrees(orientation[2].toDouble())
        if (!trueHeading.isFinite() || !pitch.isFinite() || !roll.isFinite()) {
            return null
        }
        return DeviceOrientation(trueHeading, pitch, roll)
    }

    private fun currentDeclinationDegrees(): Double {
        val lat = latitude ?: return 0.0
        val lng = longitude ?: return 0.0
        val now = System.currentTimeMillis()
        if (lat == cachedDeclinationLatitude &&
            lng == cachedDeclinationLongitude &&
            now - cachedDeclinationTimestamp < DECLINATION_CACHE_MILLIS
        ) {
            return cachedDeclination
        }
        return try {
            val field = GeomagneticField(
                lat.toFloat(),
                lng.toFloat(),
                0f,
                now,
            )
            val declination = field.declination.toDouble()
            cachedDeclination = declination
            cachedDeclinationLatitude = lat
            cachedDeclinationLongitude = lng
            cachedDeclinationTimestamp = now
            declination
        } catch (_: RuntimeException) {
            0.0
        }
    }

    @Suppress("DEPRECATION")
    private fun displayRotation(): Int {
        return try {
            val windowManager =
                context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
            windowManager?.defaultDisplay?.rotation ?: Surface.ROTATION_0
        } catch (_: RuntimeException) {
            Surface.ROTATION_0
        }
    }

    private fun adjustForDisplayRotation(rotationMatrix: FloatArray): FloatArray {
        val rotation = displayRotation()
        if (rotation == Surface.ROTATION_0) {
            return rotationMatrix
        }
        val adjusted = FloatArray(9)
        val remapped = try {
            when (rotation) {
                Surface.ROTATION_90 -> SensorManager.remapCoordinateSystem(
                    rotationMatrix,
                    SensorManager.AXIS_Y,
                    SensorManager.AXIS_MINUS_X,
                    adjusted,
                )

                Surface.ROTATION_180 -> SensorManager.remapCoordinateSystem(
                    rotationMatrix,
                    SensorManager.AXIS_MINUS_X,
                    SensorManager.AXIS_MINUS_Y,
                    adjusted,
                )

                Surface.ROTATION_270 -> SensorManager.remapCoordinateSystem(
                    rotationMatrix,
                    SensorManager.AXIS_MINUS_Y,
                    SensorManager.AXIS_X,
                    adjusted,
                )

                else -> false
            }
        } catch (_: RuntimeException) {
            false
        }
        return if (remapped) adjusted else rotationMatrix
    }

    private fun currentSensorName(): String {
        return when (mode) {
            MODE_ROTATION_VECTOR -> SENSOR_ROTATION_VECTOR
            MODE_GEOMAGNETIC_ROTATION_VECTOR -> SENSOR_GEOMAGNETIC_ROTATION_VECTOR
            MODE_ACCELEROMETER_MAGNETOMETER -> SENSOR_ACCELEROMETER_MAGNETOMETER
            else -> SENSOR_UNAVAILABLE
        }
    }

    private fun emitReading(
        available: Boolean,
        heading: Double?,
        magneticField: Double?,
        accuracy: Int,
        sensorName: String,
        pitch: Double? = null,
        roll: Double? = null,
    ) {
        val sink = eventSink ?: return
        val payload = HashMap<String, Any?>()
        payload["available"] = available
        payload["heading"] = heading
        payload["magneticField"] = magneticField
        payload["accuracy"] = accuracy
        payload["sensor"] = sensorName
        payload["pitch"] = pitch
        payload["roll"] = roll
        sink.success(payload)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        // تُقرأ الدقة من event.accuracy في كل قراءة؛ لا حاجة لإجراء إضافي هنا.
    }

    private fun normalizeDegrees(angle: Double): Double {
        val value = angle % 360.0
        return if (value < 0.0) value + 360.0 else value
    }

    companion object {
        private const val MODE_NONE = 0
        private const val MODE_ROTATION_VECTOR = 1
        private const val MODE_GEOMAGNETIC_ROTATION_VECTOR = 2
        private const val MODE_ACCELEROMETER_MAGNETOMETER = 3
        private const val MODE_MAGNETOMETER_ONLY = 4

        private const val SENSOR_ROTATION_VECTOR = "rotation_vector"
        private const val SENSOR_GEOMAGNETIC_ROTATION_VECTOR =
            "geomagnetic_rotation_vector"
        private const val SENSOR_ACCELEROMETER_MAGNETOMETER =
            "accelerometer_magnetometer"
        private const val SENSOR_UNAVAILABLE = "unavailable"

        private const val DECLINATION_CACHE_MILLIS = 60_000L
    }
}
