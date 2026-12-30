import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../screens/adhkar/adhkar_home_screen.dart';
import '../screens/qibla_screen.dart';
import '../screens/quran/quran_reader_screen.dart';
import '../services/adhkar_share_service.dart';
import '../widgets/app_bottom_bar.dart';

/// اسم من أسماء الله الحسنى برقمه ومعناه والدعاء به.
class AllahName {
  const AllahName({
    required this.number,
    required this.name,
    required this.meaning,
    required this.dua,
  });

  final int number;
  final String name;
  final String meaning;
  final String dua;
}

/// أسماء الله الحسنى التسعة والتسعون بالترتيب المشهور، ومعانيها
/// مختصرات أصلية مبنية على المراجع التراثية، والدعاء بها صيغ مقترحة
/// بالتوسل بالاسم عملًا بقوله تعالى «ولله الأسماء الحسنى فادعوه بها»
/// (الأعراف ١٨٠)، وليست منسوبة لحديث. المصادر موثقة في
/// assets/allah_names/ALLAH_NAMES_SOURCE.md.
const List<AllahName> allahNames = <AllahName>[
  AllahName(
    number: 1,
    name: 'الرحمن',
    meaning: 'ذو الرحمة الواسعة التي وسعت كل شيء، يرحم جميع خلقه في الدنيا، ويرحم المؤمنين في الآخرة رحمة خاصة بهم.',
    dua: 'اللهم يا رحمن، ارحمني واغفر لي، واجعلني من عبادك المرحومين في الدنيا والآخرة.',
  ),
  AllahName(
    number: 2,
    name: 'الرحيم',
    meaning: 'المنعم برحمته على عباده المؤمنين، يوصل إليهم رحمته وفضله في الدنيا والآخرة.',
    dua: 'اللهم يا رحيم، ارحمني برحمتك الواسعة، ولا تكلني إلى نفسي طرفة عين.',
  ),
  AllahName(
    number: 3,
    name: 'الملك',
    meaning: 'المتصرف في ملكه كيف يشاء، له الملك كله، لا ينازعه فيه أحد.',
    dua: 'اللهم يا ملك، لك الملك كله، فدبر أمري واصرف عني كل سوء.',
  ),
  AllahName(
    number: 4,
    name: 'القدوس',
    meaning: 'المنزه عن كل نقص وعيب، المبارك المطهر في ذاته وصفاته وأفعاله.',
    dua: 'اللهم يا قدوس، طهر قلبي من كل ذنب، واجعلني من عبادك الصالحين.',
  ),
  AllahName(
    number: 5,
    name: 'السلام',
    meaning: 'السالم من كل عيب ونقص، ومسلّم عباده المؤمنين من الظلم والخوف.',
    dua: 'اللهم يا سلام، سلّمني من كل شر، واجعل قلبي مطمئنًا بذكرك.',
  ),
  AllahName(
    number: 6,
    name: 'المؤمن',
    meaning: 'المصدّق رسله وعباده المؤمنين، والمؤمّن عباده من الخوف والظلم.',
    dua: 'اللهم يا مؤمن، آمنّي من كل خوف، وثبّت قلبي على الإيمان.',
  ),
  AllahName(
    number: 7,
    name: 'المهيمن',
    meaning: 'الشاهد على خلقه، القائم على تدبير أمورهم وحفظهم ومراقبتهم.',
    dua: 'اللهم يا مهيمن، احفظني بحفظك، وتولَّ أمري كله يا رب.',
  ),
  AllahName(
    number: 8,
    name: 'العزيز',
    meaning: 'الغالب الذي لا يُقهر، له العزة الكاملة في ذاته وصفاته وأفعاله.',
    dua: 'اللهم يا عزيز، أعزني بطاعتك، ولا تذلني بمعصيتك.',
  ),
  AllahName(
    number: 9,
    name: 'الجبار',
    meaning: 'العالي على خلقه القاهر لهم، الذي يجبر كسر الضعفاء والمنكسرين.',
    dua: 'اللهم يا جبار، اجبر كسري وارحم ضعفي وقلة حيلتي.',
  ),
  AllahName(
    number: 10,
    name: 'المتكبر',
    meaning: 'المتعالي عن صفات الخلق ونقائصهم، له الكبرياء والعظمة وحده.',
    dua: 'اللهم يا متكبر، لك الكبرياء والعظمة، فاجعل قلبي خاشعًا لك متواضعًا لعبادك.',
  ),
  AllahName(
    number: 11,
    name: 'الخالق',
    meaning: 'المبدع لخلقه على غير مثال سابق، المقدّر لهم أرزاقهم وآجالهم.',
    dua: 'اللهم يا خالق، أحسن خَلقي وخُلُقي، وبارك لي فيما خلقت لي.',
  ),
  AllahName(
    number: 12,
    name: 'البارئ',
    meaning: 'المنشئ لخلقه بريئًا من التفاوت والنقص، المبدع لهم كيف شاء.',
    dua: 'اللهم يا بارئ، برّئني من كل ذنب ومرض، واجعلني سليم القلب والبدن.',
  ),
  AllahName(
    number: 13,
    name: 'المصور',
    meaning: 'الذي صوّر خلقه كيف شاء في أحسن صورة وأكمل هيئة.',
    dua: 'اللهم يا مصور، حسّن صورتي وسيرتي، واجعلني ممن تحبهم وترضى عنهم.',
  ),
  AllahName(
    number: 14,
    name: 'الغفار',
    meaning: 'كثير المغفرة لذنوب عباده مهما عظمت وتكررت، يسترها ويتجاوز عنها.',
    dua: 'اللهم يا غفار، اغفر لي ذنوبي كلها، دقها وجلها، أولها وآخرها.',
  ),
  AllahName(
    number: 15,
    name: 'القهار',
    meaning: 'الذي قهر كل شيء وغلبه، وخضعت له الرقاب وذلّت له الجبابرة.',
    dua: 'اللهم يا قهار، اقهر عني كل عدو وشر، واحفظني بقدرتك.',
  ),
  AllahName(
    number: 16,
    name: 'الوهاب',
    meaning: 'كثير العطاء بلا عوض، يهب لمن يشاء ما يشاء من فضله وكرمه.',
    dua: 'اللهم يا وهاب، هب لي من لدنك رحمة وفضلًا، إنك أنت الوهاب.',
  ),
  AllahName(
    number: 17,
    name: 'الرزاق',
    meaning: 'المتكفل بأرزاق جميع خلقه، يوصلها إليهم في أوقاتها كيف يشاء.',
    dua: 'اللهم يا رزاق، ارزقني رزقًا حلالًا طيبًا واسعًا مباركًا فيه.',
  ),
  AllahName(
    number: 18,
    name: 'الفتاح',
    meaning: 'الذي يفتح أبواب الرحمة والرزق لعباده، ويحكم بينهم بالعدل والحق.',
    dua: 'اللهم يا فتاح، افتح لي أبواب رحمتك ورزقك وفضلك.',
  ),
  AllahName(
    number: 19,
    name: 'العليم',
    meaning: 'المحيط علمه بكل شيء، لا يخفى عليه شيء في الأرض ولا في السماء.',
    dua: 'اللهم يا عليم، علّمني ما ينفعني، وانفعني بما علمتني.',
  ),
  AllahName(
    number: 20,
    name: 'القابض',
    meaning: 'الذي يقبض الرزق عمن يشاء بحكمته وعدله، ويقبض الأرواح بآجالها.',
    dua: 'اللهم يا قابض، اقبض عني كل شر وضر، ولا تقبضني إلا وأنت راضٍ عني.',
  ),
  AllahName(
    number: 21,
    name: 'الباسط',
    meaning: 'الذي يبسط الرزق لمن يشاء بفضله وحكمته، ويوسع على عباده.',
    dua: 'اللهم يا باسط، ابسط عليّ من رزقك وفضلك ورحمتك.',
  ),
  AllahName(
    number: 22,
    name: 'الخافض',
    meaning: 'الذي يخفض الجبابرة والمتكبرين ويذلهم بعدله وحكمته.',
    dua: 'اللهم يا خافض، اخفض عني كل ظالم ومتكبر، واحفظني من شرهم.',
  ),
  AllahName(
    number: 23,
    name: 'الرافع',
    meaning: 'الذي يرفع أولياءه بالطاعة والإيمان، ويرفع من يشاء بفضله.',
    dua: 'اللهم يا رافع، ارفع درجتي في الدنيا والآخرة، واجعلني من عبادك الصالحين.',
  ),
  AllahName(
    number: 24,
    name: 'المعز',
    meaning: 'الذي يهب العزة لمن يشاء من عباده بطاعته وقربه.',
    dua: 'اللهم يا معز، أعزني بالإسلام والإيمان، ولا تجعل عزتي إلا بك.',
  ),
  AllahName(
    number: 25,
    name: 'المذل',
    meaning: 'الذي يذل من يشاء بعدله وحكمته، لا راد لقضائه.',
    dua: 'اللهم يا مذل، لا تذلني لأحد من خلقك، واجعل عزتي وكرامتي عندك.',
  ),
  AllahName(
    number: 26,
    name: 'السميع',
    meaning: 'الذي يسمع كل شيء، لا يخفى عليه صوت ولا سر ولا نجوى.',
    dua: 'اللهم يا سميع، اسمع دعائي واستجب لي، إنك سميع الدعاء.',
  ),
  AllahName(
    number: 27,
    name: 'البصير',
    meaning: 'الذي يرى كل شيء، لا يغيب عن بصره شيء مهما دق أو خفي.',
    dua: 'اللهم يا بصير، بصّرني بعيوبي واهدني لأحسن الأعمال والأخلاق.',
  ),
  AllahName(
    number: 28,
    name: 'الحكم',
    meaning: 'العدل في قضائه، الذي يحكم بين عباده بالحق والعدل.',
    dua: 'اللهم يا حكم، احكم لي بالحق، واهدني لما اختلف فيه من الحق بإذنك.',
  ),
  AllahName(
    number: 29,
    name: 'العدل',
    meaning: 'المنزه عن الظلم والجور في أحكامه وأفعاله، العدل في كل شيء.',
    dua: 'اللهم يا عدل، اجعلني من أهل العدل والإنصاف، وانصرني على من ظلمني.',
  ),
  AllahName(
    number: 30,
    name: 'اللطيف',
    meaning: 'البر بعباده الرفيق بهم، العليم بدقائق الأمور وخفاياها.',
    dua: 'اللهم يا لطيف، الطف بي في قضائك، واصرف عني كل بلاء.',
  ),
  AllahName(
    number: 31,
    name: 'الخبير',
    meaning: 'العليم ببواطن الأمور وخفاياها، لا يعزب عنه شيء في الأرض ولا في السماء.',
    dua: 'اللهم يا خبير، أنت أعلم بحالي، فدبر لي أمري واختر لي الخير.',
  ),
  AllahName(
    number: 32,
    name: 'الحليم',
    meaning: 'الذي لا يعاجل العصاة بالعقوبة، يمهلهم ليتوبوا ويرجعوا إليه.',
    dua: 'اللهم يا حليم، احلم عليّ واغفر لي، ولا تعاجلني بالعقوبة على ذنوبي.',
  ),
  AllahName(
    number: 33,
    name: 'العظيم',
    meaning: 'ذو العظمة والجلال، الذي تصغر عند عظمته كل عظمة.',
    dua: 'اللهم يا عظيم، عظّم أجري واغفر ذنبي، واجعلني من عبادك المقربين.',
  ),
  AllahName(
    number: 34,
    name: 'الغفور',
    meaning: 'الذي يستر ذنوب عباده ويتجاوز عنها، لا يؤاخذهم بها إذا تابوا.',
    dua: 'اللهم يا غفور، اغفر لي وارحمني، إنك أنت الغفور الرحيم.',
  ),
  AllahName(
    number: 35,
    name: 'الشكور',
    meaning: 'الذي يجازي على العمل القليل بالأجر الكثير، ويضاعف الحسنات لعباده.',
    dua: 'اللهم يا شكور، تقبل عملي القليل، وضاعف لي الأجر والثواب.',
  ),
  AllahName(
    number: 36,
    name: 'العلي',
    meaning: 'المتعالي فوق خلقه بذاته وقدره وقهره، العالي على كل شيء.',
    dua: 'اللهم يا علي، ارفعني بطاعتك، واجعلني من عبادك الأعلين عندك.',
  ),
  AllahName(
    number: 37,
    name: 'الكبير',
    meaning: 'الأكبر من كل شيء، ذو الكبرياء والعظمة والجلال.',
    dua: 'اللهم يا كبير، أنت أكبر من كل هم وغم، ففرج همي واكشف كربي.',
  ),
  AllahName(
    number: 38,
    name: 'الحفيظ',
    meaning: 'الحافظ لكل شيء، الذي لا يغيب عنه شيء ولا يضيع عنده شيء.',
    dua: 'اللهم يا حفيظ، احفظني من بين يدي ومن خلفي وعن يميني وعن شمالي.',
  ),
  AllahName(
    number: 39,
    name: 'المقيت',
    meaning: 'القادر المقتدر، الموصل إلى كل مخلوق قوته ورزقه الذي يقيمه.',
    dua: 'اللهم يا مقيت، أقتني من رزقك الحلال، وبارك لي فيما أعطيتني.',
  ),
  AllahName(
    number: 40,
    name: 'الحسيب',
    meaning: 'الكافي عباده ما أهمهم، المحاسب لهم على أعمالهم يوم القيامة.',
    dua: 'اللهم يا حسيب، حسبي أنت ونعم الوكيل، اكفني ما أهمني.',
  ),
  AllahName(
    number: 41,
    name: 'الجليل',
    meaning: 'ذو الجلال والعظمة والكمال في ذاته وصفاته وأفعاله.',
    dua: 'اللهم يا جليل، أجلّني بطاعتك، واجعل قلبي معظّمًا لك في كل حال.',
  ),
  AllahName(
    number: 42,
    name: 'الكريم',
    meaning: 'كثير الخير والعطاء، يعطي بلا مقابل ويعفو عن ذنوب عباده.',
    dua: 'اللهم يا كريم، أكرمني بفضلك وكرمك، ولا تحرمني خير ما عندك.',
  ),
  AllahName(
    number: 43,
    name: 'الرقيب',
    meaning: 'المطلع على كل شيء، الحافظ الذي لا يغيب عنه شيء من خلقه.',
    dua: 'اللهم يا رقيب، اجعلني أراقبك في السر والعلن، واحفظني من كل سوء.',
  ),
  AllahName(
    number: 44,
    name: 'المجيب',
    meaning: 'الذي يجيب دعاء من دعاه ويقضي حاجته بفضله وكرمه.',
    dua: 'اللهم يا مجيب، أجب دعائي وحقق رجائي، ولا تردني خائبًا.',
  ),
  AllahName(
    number: 45,
    name: 'الواسع',
    meaning: 'الذي وسع كل شيء رحمة وعلمًا وغنى، لا يضيق فضله عن أحد.',
    dua: 'اللهم يا واسع، وسّع عليّ في رزقي وصدري وحياتي كلها.',
  ),
  AllahName(
    number: 46,
    name: 'الحكيم',
    meaning: 'المحكم لخلقه وأمره، يضع الأشياء مواضعها بحكمته البالغة.',
    dua: 'اللهم يا حكيم، ارزقني الحكمة وحسن التدبير في أموري كلها.',
  ),
  AllahName(
    number: 47,
    name: 'الودود',
    meaning: 'المحب لأوليائه الصالحين، المحبوب في قلوب عباده المؤمنين.',
    dua: 'اللهم يا ودود، اجعلني من أحبابك، وحبب إليّ الإيمان وزينه في قلبي.',
  ),
  AllahName(
    number: 48,
    name: 'المجيد',
    meaning: 'ذو المجد والشرف والعظمة، الواسع الكرم والإحسان إلى عباده.',
    dua: 'اللهم يا مجيد، مجّد ذكري عندك، واجعلني من عبادك المكرمين.',
  ),
  AllahName(
    number: 49,
    name: 'الباعث',
    meaning: 'الذي يبعث الخلق يوم القيامة للحساب والجزاء على أعمالهم.',
    dua: 'اللهم يا باعث، ابعثني يوم القيامة في زمرة الصالحين الآمنين.',
  ),
  AllahName(
    number: 50,
    name: 'الشهيد',
    meaning: 'الحاضر الذي لا يغيب عنه شيء، الشاهد على كل شيء من خلقه.',
    dua: 'اللهم يا شهيد، أنت شاهد على حالي، فاشهد لي بالإيمان واختم لي بالحسنى.',
  ),
  AllahName(
    number: 51,
    name: 'الحق',
    meaning: 'الثابت الذي لا يزول، وقوله الحق ووعده الحق ولقاؤه حق.',
    dua: 'اللهم يا حق، أرني الحق حقًا وارزقني اتباعه، وأرني الباطل باطلًا وارزقني اجتنابه.',
  ),
  AllahName(
    number: 52,
    name: 'الوكيل',
    meaning: 'المتكفل بأرزاق عباده وتدبير أمورهم، الكافي من توكل عليه.',
    dua: 'اللهم يا وكيل، توكلت عليك وفوضت أمري إليك، فاكفني كل شيء.',
  ),
  AllahName(
    number: 53,
    name: 'القوي',
    meaning: 'كامل القدرة الذي لا يعجزه شيء، القوي على كل شيء.',
    dua: 'اللهم يا قوي، قوّني على طاعتك، واصرف عني الضعف والعجز.',
  ),
  AllahName(
    number: 54,
    name: 'المتين',
    meaning: 'شديد القوة الذي لا يلحقه تعب ولا مشقة في تدبير خلقه.',
    dua: 'اللهم يا متين، ثبّت قلبي على دينك، وقوّني على ما تحب وترضى.',
  ),
  AllahName(
    number: 55,
    name: 'الولي',
    meaning: 'الناصر المتولي أمور عباده المؤمنين بالحفظ والتدبير والنصر.',
    dua: 'اللهم يا ولي، تولَّ أمري كله، وكن لي وليًا ونصيرًا في الدنيا والآخرة.',
  ),
  AllahName(
    number: 56,
    name: 'الحميد',
    meaning: 'المستحق للحمد والثناء في كل حال، المحمود في ذاته وصفاته وأفعاله.',
    dua: 'اللهم يا حميد، لك الحمد كله، فاجعلني من عبادك الحامدين الشاكرين.',
  ),
  AllahName(
    number: 57,
    name: 'المحصي',
    meaning: 'الذي أحصى كل شيء عددًا وعلمًا، لا يفوته شيء من خلقه.',
    dua: 'اللهم يا محصي، أحصيت عليّ ذنوبي، فاغفرها لي وامحها عني.',
  ),
  AllahName(
    number: 58,
    name: 'المبدئ',
    meaning: 'الذي بدأ الخلق وأنشأه من غير مثال سابق بقدرته وحكمته.',
    dua: 'اللهم يا مبدئ، ابدأ لي أيامي بالخير، واختمها بالرضا والقبول.',
  ),
  AllahName(
    number: 59,
    name: 'المعيد',
    meaning: 'الذي يعيد الخلق بعد الموت للبعث والحساب والجزاء.',
    dua: 'اللهم يا معيد، أعدني إليك تائبًا مقبولًا، وابعثني في زمرة الصالحين.',
  ),
  AllahName(
    number: 60,
    name: 'المحيي',
    meaning: 'الذي يهب الحياة لمن يشاء من خلقه، ويحيي القلوب بالإيمان.',
    dua: 'اللهم يا محيي، أحيِ قلبي بالإيمان والقرآن، ولا تجعله غافلًا عنك.',
  ),
  AllahName(
    number: 61,
    name: 'المميت',
    meaning: 'الذي كتب الموت على خلقه وقدّره عليهم بآجال معلومة.',
    dua: 'اللهم يا مميت، أحسن خاتمتي، وتوفني وأنت راضٍ عني.',
  ),
  AllahName(
    number: 62,
    name: 'الحي',
    meaning: 'كامل الحياة الذي لا يموت ولا يزول، حياة كاملة لا نقص فيها.',
    dua: 'اللهم يا حي، أحيِ قلبي بذكرك، واجعل حياتي كلها في طاعتك.',
  ),
  AllahName(
    number: 63,
    name: 'القيوم',
    meaning: 'القائم بنفسه الغني عن خلقه، المقيم لتدبير خلقه وحفظهم.',
    dua: 'اللهم يا حي يا قيوم، برحمتك أستغيث، أصلح لي شأني كله.',
  ),
  AllahName(
    number: 64,
    name: 'الواجد',
    meaning: 'الغني الذي لا يفتقر إلى شيء، وكل شيء مفتقر إليه.',
    dua: 'اللهم يا واجد، أغنني بفضلك عمن سواك، ولا تحوجني لأحد من خلقك.',
  ),
  AllahName(
    number: 65,
    name: 'الماجد',
    meaning: 'ذو المجد والشرف والكرم الواسع، العظيم في صفاته وأفعاله.',
    dua: 'اللهم يا ماجد، ارزقني من مجدك وكرمك ما تقر به عيني.',
  ),
  AllahName(
    number: 66,
    name: 'الواحد',
    meaning: 'المنفرد بالألوهية والربوبية، لا شريك له في ملكه وصفاته.',
    dua: 'اللهم يا واحد، وحّد قلبي على محبتك وطاعتك، ولا تجعل فيه سواك.',
  ),
  AllahName(
    number: 67,
    name: 'الأحد',
    meaning: 'المنفرد بالوحدانية، لا نظير له ولا شبيه ولا مثيل.',
    dua: 'اللهم يا أحد، اجعلني مخلصًا لك وحدك في قولي وعملي ونيتي.',
  ),
  AllahName(
    number: 68,
    name: 'الصمد',
    meaning: 'السيد الذي يُقصد في الحوائج، الكامل في صفاته الغني عن خلقه.',
    dua: 'اللهم يا صمد، إليك أقصد في حاجتي، فاقضها لي بفضلك وكرمك.',
  ),
  AllahName(
    number: 69,
    name: 'القادر',
    meaning: 'كامل القدرة على كل شيء، لا يعجزه شيء في الأرض ولا في السماء.',
    dua: 'اللهم يا قادر، أنت قادر على كل شيء، فحقق لي ما أتمنى من الخير.',
  ),
  AllahName(
    number: 70,
    name: 'المقتدر',
    meaning: 'تام القدرة الذي يقدر على ما يشاء كيف يشاء، لا يمتنع عليه شيء.',
    dua: 'اللهم يا مقتدر، قدّر لي الخير حيث كان، واصرف عني كل شر.',
  ),
  AllahName(
    number: 71,
    name: 'المقدم',
    meaning: 'الذي يقدم من يشاء من خلقه بفضله وحكمته إلى مراتب القرب.',
    dua: 'اللهم يا مقدم، قدّمني في طاعتك وقربك، ولا تؤخرني عن رضاك.',
  ),
  AllahName(
    number: 72,
    name: 'المؤخر',
    meaning: 'الذي يؤخر من يشاء بعدله وحكمته، لا راد لقضائه.',
    dua: 'اللهم يا مؤخر، لا تؤخر عني خيرًا كتبته لي، وعجّل لي بالفرج.',
  ),
  AllahName(
    number: 73,
    name: 'الأول',
    meaning: 'الذي ليس قبله شيء، كان ولم يكن شيء قبله.',
    dua: 'اللهم يا أول، اجعل أول أمري رضاك، وآخره الجنة.',
  ),
  AllahName(
    number: 74,
    name: 'الآخر',
    meaning: 'الذي ليس بعده شيء، الباقي بعد فناء خلقه كلهم.',
    dua: 'اللهم يا آخر، اختم لي بالحسنى، واجعل آخر كلامي لا إله إلا الله.',
  ),
  AllahName(
    number: 75,
    name: 'الظاهر',
    meaning: 'الذي ليس فوقه شيء، الظاهر بآياته ودلائل وحدانيته في خلقه.',
    dua: 'اللهم يا ظاهر، أظهر لي الحق واهدني إليه، واحفظني بظهور قدرتك.',
  ),
  AllahName(
    number: 76,
    name: 'الباطن',
    meaning: 'الذي ليس دونه شيء، المحتجب عن أبصار خلقه، العليم بالخفايا.',
    dua: 'اللهم يا باطن، أصلح باطني وسريرتي، واجعل خفيّ عملي خيرًا من ظاهره.',
  ),
  AllahName(
    number: 77,
    name: 'الوالي',
    meaning: 'المالك للأشياء المتصرف فيها، المتولي تدبير خلقه وحفظهم.',
    dua: 'اللهم يا والي، تولَّ أمري وأمر أهلي، واحفظنا بحفظك يا رب.',
  ),
  AllahName(
    number: 78,
    name: 'المتعالي',
    meaning: 'المنزه عن صفات الخلق ونقائصهم، العالي فوق كل شيء بقدره وقهره.',
    dua: 'اللهم يا متعالي، تعالىت عن كل نقص، فاجعل قلبي خاضعًا لعظمتك.',
  ),
  AllahName(
    number: 79,
    name: 'البر',
    meaning: 'اللطيف بعباده، كثير الإحسان إليهم والرفق بهم في كل حال.',
    dua: 'اللهم يا بر، برّ بي وارفق بي، واجعلني بارًا بوالديّ وعبادك.',
  ),
  AllahName(
    number: 80,
    name: 'التواب',
    meaning: 'الذي يقبل توبة عباده مهما تكررت ذنوبهم، ويوفقهم للتوبة.',
    dua: 'اللهم يا تواب، تب عليّ إنك أنت التواب الرحيم، واقبل توبتي.',
  ),
  AllahName(
    number: 81,
    name: 'المنتقم',
    meaning: 'الذي ينتقم ممن عصاه وأصر على معصيته بعد الإعذار والإنذار.',
    dua: 'اللهم يا منتقم، انتقم لي ممن ظلمني، واحفظني من غضبك وعقابك.',
  ),
  AllahName(
    number: 82,
    name: 'العفو',
    meaning: 'الذي يمحو ذنوب عباده ويتجاوز عنها، لا يؤاخذهم بها.',
    dua: 'اللهم يا عفو، اعفُ عني وعن والديّ، إنك عفو تحب العفو فاعفُ عنا.',
  ),
  AllahName(
    number: 83,
    name: 'الرؤوف',
    meaning: 'شديد الرأفة والرحمة بعباده، الرفيق بهم في قضائه وقدره.',
    dua: 'اللهم يا رؤوف، ارأف بحالي وارحمني، واصرف عني كل بلاء.',
  ),
  AllahName(
    number: 84,
    name: 'مالك الملك',
    meaning: 'المالك للملك كله، يؤتي الملك من يشاء وينزعه ممن يشاء.',
    dua: 'اللهم يا مالك الملك، تؤتي الملك من تشاء، فارزقني من فضلك وكرمك.',
  ),
  AllahName(
    number: 85,
    name: 'ذو الجلال والإكرام',
    meaning: 'ذو العظمة والجلال، المستحق وحده للإكرام والتعظيم والإجلال.',
    dua: 'اللهم يا ذا الجلال والإكرام، أكرمني بفضلك، واجعلني من عبادك المكرمين.',
  ),
  AllahName(
    number: 86,
    name: 'المقسط',
    meaning: 'العادل في حكمه، المنصف للمظلوم من الظالم يوم القيامة.',
    dua: 'اللهم يا مقسط، أنصفني ممن ظلمني، واجعلني من أهل العدل والإنصاف.',
  ),
  AllahName(
    number: 87,
    name: 'الجامع',
    meaning: 'الذي يجمع الخلق ليوم لا ريب فيه، ويجمع ما يشاء كيف يشاء.',
    dua: 'اللهم يا جامع، اجمعني بمن أحب في جناتك، واجمع لي خيري الدنيا والآخرة.',
  ),
  AllahName(
    number: 88,
    name: 'الغني',
    meaning: 'المستغني عن كل ما سواه، وكل شيء مفتقر إليه في كل حال.',
    dua: 'اللهم يا غني، أغنني بحلالك عن حرامك، وبفضلك عمن سواك.',
  ),
  AllahName(
    number: 89,
    name: 'المغني',
    meaning: 'الذي يغني من يشاء من عباده بفضله وكرمه وجوده.',
    dua: 'اللهم يا مغني، أغنني من فضلك الواسع، وبارك لي فيما رزقتني.',
  ),
  AllahName(
    number: 90,
    name: 'المانع',
    meaning: 'الذي يمنع العطاء عمن يشاء بحكمته، ويمنع الضر عن أوليائه.',
    dua: 'اللهم يا مانع، امنع عني كل شر وضر، ولا تمنع عني فضلك ورحمتك.',
  ),
  AllahName(
    number: 91,
    name: 'الضار',
    meaning: 'الذي يقدر الضر على من يشاء بحكمته وعدله، لا ضار إلا بإذنه.',
    dua: 'اللهم يا ضار، اصرف عني كل ضر وبلاء، ولا تضرني في ديني ودنياي.',
  ),
  AllahName(
    number: 92,
    name: 'النافع',
    meaning: 'الذي يقدر النفع لمن يشاء بفضله ورحمته، لا نافع إلا بإذنه.',
    dua: 'اللهم يا نافع، انفعني بما علمتني، واجعلني نافعًا لعبادك.',
  ),
  AllahName(
    number: 93,
    name: 'النور',
    meaning: 'نور السماوات والأرض، الهادي أهلها إلى الحق بنوره وهداه.',
    dua: 'اللهم يا نور، نوّر قلبي وقبري وطريقي، واجعل لي نورًا أمشي به.',
  ),
  AllahName(
    number: 94,
    name: 'الهادي',
    meaning: 'الذي يهدي من يشاء إلى الحق والصراط المستقيم بفضله.',
    dua: 'اللهم يا هادي، اهدني صراطك المستقيم، وثبّتني على الهدى حتى ألقاك.',
  ),
  AllahName(
    number: 95,
    name: 'البديع',
    meaning: 'مبدع الخلق على غير مثال سابق، المتفرد بصفات الكمال والجلال.',
    dua: 'اللهم يا بديع، أبدع لي في قدري كل خير، واصرف عني كل شر.',
  ),
  AllahName(
    number: 96,
    name: 'الباقي',
    meaning: 'الدائم الذي لا يفنى ولا يزول، الباقي بعد فناء كل شيء.',
    dua: 'اللهم يا باقي، اجعل عملي الصالح باقيًا لي بعد موتي، وتقبله مني.',
  ),
  AllahName(
    number: 97,
    name: 'الوارث',
    meaning: 'الباقي بعد فناء خلقه، الذي يرث الأرض ومن عليها وإليه يرجعون.',
    dua: 'اللهم يا وارث، لا تذرني فردًا وأنت خير الوارثين، وارزقني الذرية الصالحة.',
  ),
  AllahName(
    number: 98,
    name: 'الرشيد',
    meaning: 'المرشد لخلقه إلى مصالحهم، المحكم لتدبيره بلا معين ولا مشير.',
    dua: 'اللهم يا رشيد، أرشدني إلى ما فيه صلاح ديني ودنياي وآخرتي.',
  ),
  AllahName(
    number: 99,
    name: 'الصبور',
    meaning: 'الذي لا يعاجل العصاة بالعقوبة، يمهلهم إلى أجل مسمى عنده.',
    dua: 'اللهم يا صبور، ارزقني الصبر على طاعتك وعن معصيتك وعلى قضائك.',
  ),
];

/// قسم أسماء الله الحسنى: مستطيل علوي بالحديث، بحث، شبكة الأسماء
/// التسعة والتسعين، والضغط على الاسم يفتح ورقة كريمية من تحت فيها
/// معناه والدعاء به والمفضلة ونسخ ومشاركة والاسم التالي/السابق.
class AllahNamesScreen extends StatefulWidget {
  const AllahNamesScreen({super.key, this.initialNameNumber});

  /// اسم يفتح مباشرة من الأمر الصوتي برقمه في القائمة.
  final int? initialNameNumber;

  @override
  State<AllahNamesScreen> createState() => _AllahNamesScreenState();
}

class _AllahNamesScreenState extends State<AllahNamesScreen> {
  static const String _favoritesKey = 'allah_names_favorites';

  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  Set<int> _favorites = <int>{};
  int? _selectedNumber;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    final int? initial = widget.initialNameNumber;
    if (initial != null && initial >= 1 && initial <= allahNames.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openName(allahNames[initial - 1]);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> saved =
        prefs.getStringList(_favoritesKey) ?? const <String>[];
    if (!mounted) return;
    setState(() {
      _favorites = saved
          .map((String value) => int.tryParse(value))
          .whereType<int>()
          .toSet();
    });
  }

  Future<void> _toggleFavorite(int number) async {
    setState(() {
      if (_favorites.contains(number)) {
        _favorites.remove(number);
      } else {
        _favorites.add(number);
      }
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _favoritesKey,
      _favorites.map((int value) => '$value').toList(),
    );
  }

  /// تطبيع البحث: تشكيل وهمزات وتاء مربوطة وذال/زاي، زي المايك.
  String _normalize(String text) {
    String t = text.toLowerCase();
    t = t.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    t = t
        .replaceAll('إ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ذ', 'ز');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _num(int value, bool ar) {
    if (!ar) return '$value';
    const List<String> digits = <String>[
      '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
    ];
    return '$value'.split('').map((String c) {
      final int? d = int.tryParse(c);
      return d == null ? c : digits[d];
    }).join();
  }

  void _handleNavigationTap(int index) {
    if (index == 0) {
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    } else if (index == 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => const QuranReaderScreen(),
        ),
      );
    } else if (index == 2) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => const AdhkarHomeScreen(),
        ),
      );
    } else if (index == 3) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => const QiblaScreen(),
        ),
      );
    }
    // 4: المزيد، القسم ده مفتوح منه أصلًا.
  }

  void _openName(AllahName name) {
    setState(() => _selectedNumber = name.number);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _NameSheet(
          initial: name,
          favorites: _favorites,
          onToggleFavorite: _toggleFavorite,
          numText: _num,
        );
      },
    ).whenComplete(() {
      if (mounted) setState(() => _selectedNumber = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;

    final Color page = dark ? const Color(0xFF072B23) : const Color(0xFFE6DBC7);
    final Color card = dark ? const Color(0xFF0D3B30) : const Color(0xFFF7F0E2);
    // مستطيل علوي زي مستطيل تاريخ التقويم الهجري: أزرق في الفاتح
    // وأخضر غامق في الداكن، وكتابته كريمية في الاتنين.
    final Color banner =
        dark ? const Color(0xFF0C4F3E) : const Color(0xFF2E6C9E);
    const Color onBanner = Color(0xFFF7F3E8);
    final Color onCard = dark ? const Color(0xFFF7F3E8) : const Color(0xFF132A24);
    final Color muted =
        dark ? const Color(0xFFC9D2C8) : const Color(0xFF4C5F55);
    final Color gold = dark ? const Color(0xFFD6AD65) : const Color(0xFF7A5518);
    const Color goldFill = Color(0xFFD6AD65);
    final Color outline =
        dark ? const Color(0xFF3B6B5A) : const Color(0xFFA6977C);

    final String query = _normalize(_query);
    final List<AllahName> visible = allahNames.where((AllahName name) {
      if (query.isEmpty) return true;
      return _normalize(name.name).contains(query) ||
          _normalize(name.meaning).contains(query);
    }).toList();

    Widget nameCard(AllahName name) {
      final bool selected = _selectedNumber == name.number;
      final bool favorite = _favorites.contains(name.number);
      return Material(
        color: selected ? goldFill : card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _openName(name),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? goldFill : outline.withAlpha(140),
              ),
            ),
            child: Stack(
              children: <Widget>[
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      name.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                            selected ? const Color(0xFF132A24) : onCard,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF0D3B30)
                          : goldFill,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            _num(name.number, ar),
                            style: TextStyle(
                              color: selected
                                  ? const Color(0xFFF7F3E8)
                                  : const Color(0xFF132A24),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (favorite)
                  const PositionedDirectional(
                    bottom: 0,
                    end: 0,
                    child: Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFFD81B4A),
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: page,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_back_rounded,
                    color: onCard,
                    size: 28,
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      ar ? 'أسماء الله الحسنى' : 'Names of Allah',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: onCard,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: goldFill,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text(
                      'الله',
                      style: TextStyle(
                        color: Color(0xFF132A24),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(height: 1.4, color: gold),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: banner,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: goldFill.withAlpha(170)),
              ),
              child: Text(
                ar
                    ? 'لا أحد يعلم عدد أسماء الله الحسنى إلا هو، حيث ورد عن '
                        'الصحابي أبي هريرة رضي الله عنه أن رسول الله ﷺ قال: '
                        '(لله تسعة وتسعون اسمًا من حفظها دخل الجنة، '
                        'وإن الله وتر يحب الوتر)'
                    : 'No one knows the number of the Names of Allah except '
                        'Him. Abu Hurairah (may Allah be pleased with him) '
                        'reported that the Messenger of Allah ﷺ said: '
                        '(Allah has ninety-nine names; whoever learns them '
                        'by heart will enter Paradise, and Allah is Witr '
                        '(One) and loves the odd number.)',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: onBanner,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (String value) => setState(() => _query = value),
              style: TextStyle(color: onCard, fontSize: 16),
              decoration: InputDecoration(
                hintText: ar
                    ? 'ابحث عن اسم من أسماء الله الحسنى'
                    : 'Search for a Name of Allah',
                hintStyle: TextStyle(color: muted, fontSize: 15),
                prefixIcon: Icon(Icons.search_rounded, color: gold),
                filled: true,
                fillColor: card,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(color: outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(color: outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(color: gold, width: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Text(
                  ar ? '٩٩ اسمًا' : '99 Names',
                  style: TextStyle(
                    color: gold,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    ar
                        ? 'اضغط أي اسم لمعناه والدعاء به'
                        : 'Tap any Name for its meaning and dua',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 36),
                child: Text(
                  ar
                      ? 'لا توجد نتائج مطابقة لبحثك'
                      : 'No results match your search',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: muted,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              // صفوف من ٣ بطاقات متساوية في الصف، وتكبر على قد نصها
              // مع خط الهاتف الكبير من غير قص ولا تداخل.
              for (int row = 0; row < visible.length; row += 3)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (int col = 0; col < 3; col++) ...<Widget>[
                          if (col > 0) const SizedBox(width: 10),
                          Expanded(
                            child: row + col < visible.length
                                ? nameCard(visible[row + col])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 4,
        onTap: _handleNavigationTap,
      ),
    );
  }
}

/// ورقة الاسم الكريمية اللي تطلع من تحت: الاسم ورقمه، معناه،
/// الدعاء به في إطار، المفضلة ونسخ ومشاركة، والاسم التالي/السابق.
class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.initial,
    required this.favorites,
    required this.onToggleFavorite,
    required this.numText,
  });

  final AllahName initial;
  final Set<int> favorites;
  final Future<void> Function(int number) onToggleFavorite;
  final String Function(int value, bool ar) numText;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late AllahName _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initial;
  }

  void _move(int delta) {
    final int next = _current.number + delta;
    if (next < 1 || next > allahNames.length) return;
    setState(() => _current = allahNames[next - 1]);
  }

  String _shareText(bool ar) {
    return ar
        ? '${_current.name}\n\nمعنى الاسم: ${_current.meaning}\n\n'
            'الدعاء به: ${_current.dua}'
        : '${_current.name}\n\n${_current.meaning}\n\n${_current.dua}';
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool favorite = widget.favorites.contains(_current.number);
    final bool hasPrevious = _current.number > 1;
    final bool hasNext = _current.number < allahNames.length;

    const Color sheet = Color(0xFFF7F0E2);
    const Color ink = Color(0xFF132A24);
    const Color mutedInk = Color(0xFF6B5B3E);
    const Color goldFill = Color(0xFFD6AD65);
    const Color deepGreen = Color(0xFF0D3B30);

    Widget sectionTitle(String title) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              color: deepGreen,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Container(width: 56, height: 2.4, color: goldFill),
        ],
      );
    }

    Widget actionButton({
      required String label,
      required IconData icon,
      required bool filled,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: Material(
          color: filled ? deepGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: deepGreen, width: 1.4),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    icon,
                    size: 19,
                    color: filled
                        ? (icon == Icons.favorite_rounded
                            ? const Color(0xFFD81B4A)
                            : const Color(0xFFF7F3E8))
                        : deepGreen,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: filled
                            ? const Color(0xFFF7F3E8)
                            : deepGreen,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        decoration: BoxDecoration(
          color: sheet,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: goldFill, width: 1.4),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 52,
                  height: 5,
                  decoration: BoxDecoration(
                    color: goldFill,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: goldFill,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text(
                            widget.numText(_current.number, ar),
                            style: const TextStyle(
                              color: ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _current.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                        ),
                        Text(
                          ar
                              ? 'من أسماء الله الحسنى'
                              : 'One of the Names of Allah',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: mutedInk,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: ink,
                      size: 27,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              sectionTitle(ar ? 'معنى الاسم' : 'Meaning of the Name'),
              const SizedBox(height: 10),
              Text(
                _current.meaning,
                style: const TextStyle(
                  color: ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 18),
              sectionTitle(ar ? 'الدعاء به' : 'Dua by this Name'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: goldFill, width: 1.3),
                ),
                child: Text(
                  _current.dua,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.65,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  actionButton(
                    label: ar ? 'المفضلة' : 'Favorite',
                    icon: favorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    filled: favorite,
                    onTap: () async {
                      await widget.onToggleFavorite(_current.number);
                      if (mounted) setState(() {});
                    },
                  ),
                  const SizedBox(width: 10),
                  actionButton(
                    label: ar ? 'نسخ' : 'Copy',
                    icon: Icons.copy_rounded,
                    filled: false,
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: _shareText(ar)),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ar ? 'تم النسخ' : 'Copied',
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  actionButton(
                    label: ar ? 'مشاركة' : 'Share',
                    icon: Icons.share_rounded,
                    filled: false,
                    onTap: () {
                      const AdhkarShareService().shareText(_shareText(ar));
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextButton(
                      onPressed: hasNext ? () => _move(1) : null,
                      child: Text(
                        hasNext
                            ? (ar
                                ? 'الاسم التالي ـ ${allahNames[_current.number].name}'
                                : 'Next ـ ${allahNames[_current.number].name}')
                            : (ar ? 'الاسم التالي' : 'Next'),
                        style: TextStyle(
                          color: hasNext ? deepGreen : mutedInk.withAlpha(130),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: hasPrevious ? () => _move(-1) : null,
                      child: Text(
                        hasPrevious
                            ? (ar
                                ? 'الاسم السابق ـ ${allahNames[_current.number - 2].name}'
                                : 'Previous ـ ${allahNames[_current.number - 2].name}')
                            : (ar ? 'الاسم السابق' : 'Previous'),
                        style: TextStyle(
                          color: hasPrevious
                              ? deepGreen
                              : mutedInk.withAlpha(130),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
