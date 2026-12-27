/// Every Arabic string in the app, in one place.
///
/// The app is Arabic RTL from here on. Nothing in the screens should hold a
/// literal label: a screen asks this table, so wording changes and any future
/// language swap happen here and not in five files.
class S {
  S._();

  // Bottom bar and navigation
  static const appName = 'كب كيك';
  static const tagline = 'صوتك. ناسك. مكانك السعيد.';
  static const navHome = 'الرئيسية';
  static const navRooms = 'الغرف';
  static const navDiscover = 'اكتشف';
  static const navMessages = 'الرسائل';
  static const navProfile = 'حسابي';

  // Sign in
  static const signIn = 'تسجيل الدخول';
  static const createAccount = 'حساب جديد';
  static const email = 'البريد الإلكتروني';
  static const password = 'كلمة السر';
  static const letsGo = 'يلا بينا';
  static const username = 'اسم المستخدم';
  static const createMyAccount = 'اعمل حسابي';
  static const newAccountHint = 'الحساب الجديد بيبدأ بـ 500 عملة تجرب بيها الهدايا.';

  // Home
  static const goodVibes = 'اللمة الحلوة بتحلى بيكم';
  static const findYourPeople = 'لاقي ناسك. ادخل الغرفة واتكلم.';
  static const startRoom = 'ابدأ غرفة';
  static const exploreRooms = 'استكشف الغرف';
  static const liveNow = 'شغالة دلوقتي';
  static const followers = 'المتابعون';
  static const following = 'يتابع';
  static const likes = 'الإعجابات';
  static const balance = 'رصيدك';
  static const coins = 'عملة';
  static const diamonds = 'ألماظ';
  static const quickBadge = 'شارة';
  static const quickLevel = 'المستوى';
  static const quickId = 'معرف جميل';
  static const quickStore = 'المتجر';
  static const topSupporters = 'أكبر الداعمين';
  static const dailyMissions = 'المهام اليومية';
  static const vipBannerTitle = 'عضوية VIP';
  static const vipBannerBody = 'افتح المزيد من المميزات';
  static const seeAll = 'شوف الكل';

  // Rooms
  static const createRoom = 'اعمل غرفة';
  static const tabFollowing = 'متابع';
  static const tabLatest = 'الأحدث';
  static const tabJoined = 'تم الانضمام';
  static const joinRoom = 'ادخل الغرفة';
  static const members = 'أعضاء';
  static const roomName = 'اسم الغرفة';
  static const roomCategory = 'نوع الغرفة';
  static const cancel = 'إلغاء';
  static const create = 'اعمل';
  static const noRooms = 'مفيش غرف هنا لسه';
  static const noRoomsHint = 'افتح أول غرفة واجمع الناس.';
  static const quietHere = 'هدوء هنا…';

  // Categories
  static const catAll = 'الكل';
  static const catTalk = 'كلام';
  static const catMusic = 'موسيقى';
  static const catChill = 'قعدة';
  static const catGaming = 'ألعاب';
  static const catFriends = 'أصحاب';

  /// Canonical values stored in the database, with their Arabic labels.
  static const categoryValues = ['Talk', 'Music', 'Chill', 'Gaming', 'Friends'];
  static const categoryLabels = [catTalk, catMusic, catChill, catGaming, catFriends];
  static String categoryLabel(String value) {
    final i = categoryValues.indexOf(value);
    return i >= 0 ? categoryLabels[i] : value;
  }

  // Discover
  static const discoverTitle = 'اكتشف';
  static const search = 'دوّر';
  static const searchHint = 'دوّر على غرفة أو حد';
  static const filterCountry = 'مصر';
  static const filterCategory = 'النوع';
  static const trending = 'الأكثر شعبية';

  // Room screen
  static const stage = 'المسرح';
  static const mic = 'المايك';
  static const micOn = 'المايك مفتوح';
  static const micOff = 'المايك مقفول';
  static const gift = 'هدية';
  static const leave = 'خروج';
  static const emptySeat = 'مقعد فاضي';
  static const lockedSeat = 'مقعد مقفول';
  static const speaking = 'بيتكلم';
  static const host = 'المضيف';
  static const inTheRoom = 'الموجودين';
  static const connecting = 'بنجهز الصوت…';
  static const inRoom = 'انت في الغرفة';
  static const disconnected = 'اتقطع الاتصال بالغرفة';
  static const roomEnded = 'المضيف قفل الغرفة';
  static const tapSeatHint = 'دوس على مقعد فاضي تطلع، ودوس على مقعدك تنزل.';
  static const sendGift = 'ابعت هدية';
  static const chooseGift = 'اختار هدية';
  static const choosePerson = 'اختار مين ياخد الهدية';

  // Wallet and VIP
  static const mySpace = 'مساحتي';
  static const yourBalance = 'رصيدك';
  static const vipMembership = 'عضوية VIP';
  static const noActiveVip = 'مفيش عضوية شغالة';
  static const pickLevel = 'اختار مستوى وافتح المميزات';
  static const vipActive = 'عضوية شغالة';
  static const expires = 'بتنتهي';
  static const buy = 'اشترك';
  static const current = 'الحالي';
  static const lower = 'أقل';
  static const vipHistory = 'سجل الاشتراكات';
  static const walletActivity = 'حركة المحفظة';
  static const noActivity = 'مفيش حركة في المحفظة لسه';
  static const coinPackages = 'باقات العملات';
  static const request = 'اطلب';
  static const topupRequests = 'طلبات الشحن';
  static const payoutRequests = 'طلبات السحب';
  static const payoutBody = 'حوّل الألماظ لفلوس عن طريق فودافون كاش أو تحويل بنكي. الفريق بيراجع كل طلب.';
  static const requestPayout = 'اطلب سحب ألماظ';
  static const community = 'المجتمع';
  static const agencies = 'الوكالات والمضيفين';
  static const agenciesBody = 'انضم لوكالة أو دير فريق المضيفين';
  static const safety = 'الأمان والدعم';
  static const reportUser = 'بلّغ عن مستخدم';
  static const payoutNote = 'طلبات السحب بتراجعها إدارة كب كيك. إرسال الطلب مش معناه إنه اتحوّل.';

  // Profile
  static const myProfile = 'حسابي';
  static const displayName = 'الاسم الظاهر';
  static const displayNameHint = 'الاسم اللي يظهر في الغرف';
  static const aboutMe = 'عني';
  static const aboutHint = 'قول للناس حاجة عنك';
  static const photoUrl = 'لينك صورة الحساب';
  static const save = 'حفظ';
  static const memberBadge = 'عضو كب كيك';
  static const lockedNote = 'اسم المستخدم والإيميل بيانات حساب ومش بيتغيروا من هنا.';

  // Friends
  static const friendsTitle = 'الأصدقاء';
  static const requests = 'الطلبات';
  static const findPeople = 'لاقي ناس';
  static const add = 'ضيف';
  static const accept = 'اقبل';
  static const decline = 'ارفض';
  static const noRequests = 'مفيش طلبات جديدة';
  static const noSent = 'مفيش طلبات مبعوتة';
  static const noFriends = 'لسه مفيش أصدقاء';

  // Agencies
  static const agencyTitle = 'الوكالات والمضيفين';
  static const agencyHero = 'كبروا مع بعض 🧁';
  static const agencyHeroBody = 'انضم لوكالة، كوّن فريق مضيفين، وكبّر مجتمعك.';
  static const agencyOwner = 'صاحب الوكالة';
  static const agencyHost = 'مضيف في الوكالة';
  static const inviteCode = 'كود الدعوة';
  static const teamMembers = 'أعضاء الفريق';
  static const removeHost = 'شيل المضيف';
  static const joinAgency = 'انضم بكود';
  static const createAgency = 'اعمل وكالة';
  static const leaveAgency = 'اترك الوكالة';
  static const commissionRate = 'نسبة العمولة';
  static const joinedAgency = 'انضميت للوكالة.';
  static const createdAgency = 'الوكالة اتعملت.';
  static const leftAgency = 'سيبت الوكالة.';
  static const removedHost = 'المضيف اتشال من الوكالة.';
  static const rateUpdated = 'نسبة العمولة اتحدثت.';
  static const rateRange = 'النسبة لازم تكون بين 0% و 30%.';
  static const pendingChip = 'مستني';
  static const newRequests = 'الطلبات الجديدة';
  static const sentRequests = 'الطلبات المبعوتة';
  static const searchPeople = 'دوّر على ناس تعرفهم على كب كيك.';
  static const memberFallback = 'عضو كب كيك';

  // Common
  static const retry = 'جرب تاني';
  static const refresh = 'تحديث';
  static const saveFailed = 'مقدرناش نحفظ';
  static const loadFailed = 'مقدرناش نحمّل';
  static const loading = 'لحظة…';
  static const done = 'تم';
  static const comingSoon = 'قريب';

  // Profile picture and frames
  static const changePhoto = 'غيّر الصورة';
  static const removePhoto = 'شيل الصورة';
  static const photoHint = 'اختار صورة من معرض التليفون. الصورة بتتصغر لوحدها.';
  static const photoSaved = 'الصورة اتغيرت';
  static const photoFailed = 'مش عارف أرفع الصورة، جرب تاني';
  static const framesTitle = 'إطارات الحساب';
  static const framesEntry = 'الإطارات';
  static const framesHint = 'الإطار بيلف حوالين صورتك في البروفايل وعلى المايك في الغرف.';
  static const frameBuy = 'اشتري';
  static const frameUse = 'استخدم';
  static const frameOwned = 'معاك';
  static const frameActive = 'ده إطارك دلوقتي';
  static const frameBought = 'الإطار بقى ليك';
  static const frameInUse = 'الإطار اتظبط';
  static const takeMic = 'اطلع على المايك';
  static const leaveMic = 'انزل من المايك';
  static const micSeatHint = 'دوس على مايك فاضي تطلع عليه، ودوس تاني على مايكك تنزل.';
  static const micDown = 'نزلت من المايك';
  static const noFreeSeat = 'مفيش مايك فاضي دلوقتي';
}
