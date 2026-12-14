// Arabic (Tunisian) texts of the rider site. One entry per line: key:'arabic', // English meaning.
// Edit only the Arabic between the quotes. Keep placeholders like {n} {s} {a} {b} {y} unchanged.
// To use a quote inside a text write \' or use ’. Loaded by index.html before app.js (app.js reads window.AR).
// After editing: bump the version string V in sw.js so phones reload it.
window.AR={

  // ===== MAIN SCREEN: report button, station stop alert, report steps, toasts =====
  cta:'شفت المترو؟', // I saw the metro
  stp:'المترو واقف', // Metro stopped
  tg:'وين وصل المترو؟', // Where is the metro right now?
  line:'خط', // Line
  to:'في اتجاه', // toward
  ago:m=>m<1?'توّا':'قبل '+m+' د', // "just now" / "X min ago"
  none:'ما فماش تبليغ', // No report yet
  n45:'تبليغات في آخر 45 دقيقة', // reports (last 45 min)
  l1:'أناهو خط ؟', // Which line?
  l2:'في أناهي محطة؟', // Which station?
  l2s:'وين واقف؟', // Where is it stopped?
  l3:'لأنا اتجاه يمشي؟', // Which direction?
  tgo:'اختياري', // Optional (small label above the tag chips on the direction screen)
  tg1:'معبي', // Crowded (tag)
  tg2:'فارغ', // Empty (tag)
  tg3:'قديم', // Old train (tag)
  tg4:'جديد', // New train (tag)
  l3s:'أنا اتجاه واقف؟', // Which direction is stopped?
  ok:'يعيشك! ', // Thanks! Everyone can see it
  slow:'استنّى شوية قبل تبليغ جديد', // Please wait a bit
  err:'صار مشكل، عاود جرّب', // Problem, try again
  chk:'لحظة، نتأكّدو…', // Checking…
  bth:'ما نجّمناش نتأكّدو إنّك إنسان. طفّي الـVPN ولا مانع الإعلانات وعاود جرّب', // Couldn’t verify you’re human. Turn off VPN or ad blocker, then try aga…

  // ===== "I'M WAITING HERE" button and counter =====
  wtb:'نستنّى هنا', // I’m waiting here
  wty:'تستنّى هنا', // You’re waiting here
  wtq:'مازلت تستنّى؟ اضغط', // Still waiting? Tap
  wtc:'{n} يستنّاو', // {n} waiting
  wt1:'{n} يستنّا', // 1 person waiting (singular, Arabic only)
  wtd:'تمّ ✓', // Counted for 15 min
  wtx:'تفسخ', // Removed

  // ===== NEXT TRAIN estimate =====
  tyn:'المترو الجاي في {s}: بعد {a}–{b} د تقريبا', // Next at {s}: in about {a}–{b} min
  tyl:'متأخّر على العادة', // Later than usual
  tyu:'في العادة يجي مترو كل {a}–{b} د (تقدير)', // Usually a train every {a}–{b} min (estimate)

  // ===== OTHERS TAB (bus 4C) =====
  bus:'حافلة', // Bus
  ctb:'شفت الحافلة', // I saw the bus
  stb:'الحافلة معطلة', // Bus broken down
  tbm:'المترو', // Metro
  tbo:'وسائل نقل أخرى', // Others
  tgb:'وين وصلت الحافلة؟', // Where is the bus right now?
  obt:'وسائل نقل أخرى', // Other transport
  obs:'حافلات', // Buses
  b4v:'الخط 4C رجع مؤقتا يعوّض المترو في الأشغال: من باب سعدون لين خير الدين برك.', // Route 4C temporarily backs up the metro during the works: Bab Saadoun …

  // ===== VOTING and STOP ALERT buttons on a sighting =====
  bd:'الاتجاهين', // Both directions
  dup:'صوّتّ قبل', // Already voted
  hw:'واقف', // Stopped
  still:'مازال واقف', // Still stopped
  run:'رجع يخدم', // Running again
  conf:'تأكيد', // confirmations
  lc:'آخر تأكيد', // last confirmed
  rej:'رفض', // Reject
  bk:'رجوع', // Back

  // ===== YOUR OWN SIGHTING: label and removal =====
  you:'تبليغتك', // Your report
  rm:'فسخ', // Remove
  rmq:'متأكد؟', // Sure?
  rmd:'تفسخ', // Removed
  rml:'ما تنجّمش تفسخو: ناس شافوه غالط', // Can’t remove: others marked it wrong
  rmg:'تفسخ قبل', // Already gone
  vrm:'تفسخ صوتك', // Vote removed

  // ===== LEADERBOARD =====
  lbt:'أحسن المبلّغين', // Top riders
  lw:'الأسبوع هذا', // This week
  ll:'الأسبوع الي فات', // Last week
  lm:'30 يوم', // 30 days
  lrp:'تبليغات', // reports
  lpts:'نقطة', // pts
  ldy1:'يوم', // day
  ldy:'أيام', // days
  lyou:'إنت', // You
  lnr:'باقيلك {n} تبليغ الأسبوع هذا باش تظهر في الترتيب.', // Make {n} more report(s) this week to appear.
  lem:'ما فماش ترتيب توّا. كون إنت الأوّل!', // No ranking in this period yet. Be the first!
  lof:'ما فماش إنترنت: نورّيو آخر معلومات محفوظة', // Offline: showing saved data
  lru:'نقطة على كل تبليغ + نقطة على كل {y} (على الأكثر 3 لكل تبليغ). يتحسب تبليغ واحد برك لكل محطة كل 15 دقيقة، و8 في النهار. التبليغات اللي الركّاب يرفضوها ما تتحسبش. الأسامي تتعمل وحدها.', // 1 point per report + 1 per {y} (max 3 per report). One report per stat…
  lsm:'كيما المرة الي فاتة', // Same as last time

  // ===== THANKS, SHARE, BLOCKED, LAST UPDATE =====
  mc:'{n} من الركّاب أكّدو تبليغاتك. يعيشك على التعاون!', // {n} riders confirmed your reports. Thanks!
  mh:'عاونت الركّاب {n} مرّة', // You have helped riders {n} times
  shb:'شارك الموقع', // Share
shs:'شارك التبليغ', // v0.79
shl:'شارك الخط', // v0.79
sst:'شارك المحطّة', // v0.79
fst:'كون الأول اللي يبلّغ', // v0.79
at:'الساعة', // v0.79
asof:'الحالة على الساعة', // v0.79
  shx:'وين وصل المترو؟ شوف وبلّغ في ثواني 🚇', // Where is the metro? Check and report in seconds 🚇
  cp:'تنسخ الرابط', // Link copied
  blk:'التبليغ وقف شوية: برشا من تبليغاتك الأخيرة رفضوها الركّاب. عاود جرّب بعد شوية.', // Reports paused: several of your recent reports were rejected by other …
  upl:'آخر تحديث', // Updated
  upf:'ما نجّمناش نحدّثو، آخر تحديث', // Can’t refresh, last update

  // ===== FEEDBACK form =====
  fbt:'ابعثلنا رسالة', // Message the developers
  fbl:'عندك فكرة ولا مشكل؟ ابعثلنا', // Got an idea or a problem? Tell us
  fk1:'اقتراح', // Idea
  fk2:'مشكل', // Problem
  fk3:'آخر', // Other
  fbp:[ // placeholder of the message box: [idea, problem, other]
    'شنوّة تحب نزيدو في التطبيق؟',
    'شنوّة ما خدمش؟ في أنهي صفحة وفي أنهي وقت؟',
    'اكتب رسالتك…',
  ],
  fbh:'الرسالة تتبعث بلا إسم ولا حساب، ومعاها برك نسخة التطبيق وحجم الشاشة. نقراوها كلّها أما ما نجاوبوش.', // Sent without a name or account, with only the app version and screen s…
  fbs:'ابعث', // Send
  fbo:'يعطيك الصحة، وصلتنا رسالتك', // Thanks, message received
  fbe:'اكتب جملة على الأقل', // Write at least a sentence

  // ===== "HOW DOES IT WORK?" sheet and disclaimer =====
  hwt:'كيفاش يخدم؟', // How it works
  hwx:'فهمت', // Got it
  hwi:[["eye","الركّاب هوما اللي يبلّغو. ما فماش GPS في المترو، والمعلومة تجي من تبليغات الناس."],["tram","كل اتجاه يورّي آخر تبليغ، مثلا «قبل 5 د، باردو». وقايمة المحطات (تحت) تورّي كل التبليغات الأخيرة، وديما تخلّي آخر 3. اللي عليه دايرة هو الأحدث، والأقدم يولي باهت."],["clock","التبليغ يبقى طازج {m} دقيقة (المدة تتبدّل: أقصر كان الموقع مزحوم، وأطول كان فيه تبليغات قليلة)، وبعدها يولي باهت: معناها آخر معلومة معروفة موش الحالة توّا."],["crowd","في شاشة الاتجاه تنجم زادة تختار «معبي» ولا «فارغ»، و«قديم» ولا «جديد»، وبعد تضغط على الاتجاه. اختياري وما يزيدش حتى ضغطة. وتتبانو مع التبليغ كان يبقى طازج."],["barrier","«المترو واقف» تبقى 15 دقيقة، وكل تأكيد يطوّلها. تختار الاتجاه اللي واقف (ولا الزوز). وتتنحّى كان شافو مترو يمشي في نفس المحطة وفي نفس الاتجاه، ولا كان الركّاب قالو «رجع يخدم»."],["check","تنجم تأكّد ولا ترفض أي تبليغ بـ {y} / {n}. التبليغات الغالطة تتخبّى. وكان بلّغو في نفس المحطة ونفس الاتجاه في دقايق قليلة، التبليغ الثاني يتحسب تأكيد للأول، والمترو الواقف يبقى تبليغ واحد برك."],["trash","تبليغتك تتعلّم بـ «تبليغتك» وتنجم تفسخها (اضغط «فسخ» زوز مرّات). كان ناس شافوها غالطة ما تنجّمش تفسخها."],["tram","في «وسائل نقل أخرى» تلقى الحافلة 4C (توّا من باب سعدون لين خير الدين برك)، وتخدم بنفس الطريقة."],["tram","تبليغ بضغطة وحدة: حذا كل محطة السهم ↓ ولا ↑ يبعث تبليغ في الاتجاه هذاكا. الزر الأصفر «شفت المترو؟» يعمل نفس الشيء في 3 ضغطات وتنجم تزيد معبي، فارغ، قديم ولا جديد."],["eye","اضغط على اسم المحطة: تتحلّ بطاقة تورّي آخر تبليغ في كل اتجاه مع الساعة، وتنجم تبلّغ ولا تشارك المحطة."],["star","اضغط ☆ حذا اسم الخط باش يولّي مفضّل: يبقى فوق في الصفحة، وأوّل واحد في شريط الخطوط وفي قايمة الخطوط وقت تبلّغ."],["share","أيقونات المشاركة (على تبليغ ولا خط ولا محطة) تبعث رابط مع نص. معاينة الرابط تورّي ساعة التبليغ، مثلا «تبليغ على الساعة 14:32»، موش «قبل 3 د»، خاطر التطبيق الآخر يخزّن المعاينة."],["bulb","كان ما تلقى حتى تبليغ، ما معناهاش المترو واقف. ممكن برك حتى واحد ما بلّغ."]],
  dis:'المعلومات متاع الركّاب اللي يبلّغو: موش رسمية وممكن تكون غالطة. الموقع موش تابع لشركة نقل تونس. ما فماش حسابات: نخزّنو برك معرّف عشوائي للجهاز والأيام اللي حلّيت فيها الموقع (من غير عنوان IP).', // Community-reported information: not official and may be inaccurate. Th…

  // ===== "WHAT'S NEW?" sheet (edit together with NEWV in app.js) =====
  nwt:'شنوّة الجديد؟', // What’s new
  nwi:[["tram","تبليغ بضغطة وحدة: حذا كل محطة اضغط ↓ ولا ↑ باش تبلّغ على مترو ماشي في الاتجاه هذاكا. الزر الأصفر باقي يخدم، مع التفاصيل."],["share","تنجم تشارك تبليغ ولا خط ولا محطة. معاينة الرابط في فيسبوك وواتساب تورّي الساعة اللي تبلّغ فيها."],["eye","اضغط على اسم المحطة باش تشوف آخر التبليغات متاعها في الاتجاهين، وتبلّغ من هنا ولا تشاركها."],["star","الخطوط المفضّلة عوّضت المحطات المفضّلة: اضغط ☆ حذا اسم الخط باش يبقى فوق. محطاتك المفضّلة القديمة ولّاو خطوط مفضّلة."],["check","ما فماش تبليغ؟ الزر الجديد «كون الأول اللي يبلّغ» يوديك مباشرة لاختيار محطتك."]],


  // ===== FIRST-RUN TOUR (buttons) =====
  tuh:'جولة سريعة', // Quick tour (title)
  tus:'تخطّى', // Skip
  tun:'التالي', // Next
  tub:'رجوع', // Back
  tug:'نبدا', // Let's go (last step button)
  tud:'مثال فقط: ما يتبعث حتى شيء', // Demo: nothing is sent (badge on the demo screen)
  tut:'شوف الجولة السريعة', // Show the quick tour (button in the ? sheet)

  // ===== FIRST-RUN TOUR (captions, 8 steps in this order) =====
  tuc:["الركّاب هوما اللي يبلّغو وين المترو، ما فماش GPS. كل خط يورّي آخر التبليغات: أخضر = توّا، برتقالي = من شوية، متقطّع = قديم (آخر معلومة معروفة).","شفت المترو؟ اضغط على الزر الأصفر.","اختار الخط…","…والمحطة اللي إنت فيها…","…واتجاه المترو. هكا، 3 ضغطات برك! وكان تحب، زيد كلمة: معبي، فارغ، قديم ولا جديد.","تمّ! الكل يشوف تبليغك. هذا مجرّد مثال: ما تبعثش حتى حاجة.","أسرع: حذا كل محطة اضغط ↓ ولا ↑ وتبلّغ بضغطة وحدة. واضغط على اسم المحطة باش تشوف آخر التبليغات متاعها.","شفت تبليغ صحيح ولا غالط؟ أكّدو بـ ✓ ولا ارفضو بـ ✕. التبليغات الغالطة تتخبّى.","تستنّى المترو في محطة؟ اضغط «نستنّى هنا» باش يعرفو الناس قدّاش يستنّاو. وكان المترو واقف استعمل الزر الأحمر «المترو واقف».","تنجم تشارك تبليغ ولا خط ولا محطة برابط. المعاينة (فيسبوك، واتساب…) تورّي الساعة اللي تبلّغ فيها، مثلا «تبليغ على الساعة 14:32».","اضغط ☆ حذا اسم الخط باش يولّي خطّك المفضّل: يبقى فوق في الصفحة ويظهر الأول وقت تبلّغ."],

  // ===== INSTALL APP =====
  inst:'ثبّت التطبيق', // Install app
  instd:'يتحلّ أسرع من الشاشة الرئيسية، كيف أي تطبيق', // Opens faster from your home screen, like a real app
  instb:'ثبّت', // Install (button)
  instm:'من قايمة المتصفح (⋮) اختار «تثبيت التطبيق»', // Browser menu, then Install app (shown after a cancelled install)
  ios:'آيفون: مشاركة ثم «إضافة إلى الشاشة الرئيسية»', // iPhone: Share, then “Add to Home Screen”
  mnu:'القائمة',
  favt:'خط مفضّل',
  favh:'اضغط على ☆ بحذا اسم الخطّ باش يقعد الفوق.',
  ttt:'وقت الرحلة',
  tth:'معدّل الدقايق بين المحطّات، محسوب من تبليغات الركّاب. اضغط على محطّة الانطلاق ومبعد محطّة الوصول.',
  tto:'توّا اضغط على محطّة الوصول.', // Now tap your end station
  ttn:'مازالت ما فماش بيانات كافية لهذا الخطّ.', // Not enough data for this line yet
  ttg:'بيانات ناقصة في {k} مقطع.', // Missing data on {k} segment(s)
  tte:'من أوّل محطّة لآخر محطّة', // End to end
  ttc:'مسح', // Clear
  tts:'انطلاق', // Start
  ttd:'وصول', // End
  ttp:'محطّات', // stops
  ttf:'تقدير مبني على تبليغات الناس، موش جدول رسمي.', // Crowd-based estimate, not an official timetable
  skn:'أيّام ورا بعضها: {n}', // {n} days in a row (number after the noun on purpose: no plural agreement)
  skn:'أيّام ورا بعضها: {n}', // {n} days in a row (number after the noun on purpose: no plural agreement)
  skb:'أحسن سلسلة: {n}', // Best: {n}
  skr:'هذا أحسن رقم عندك', // Your personal best
  skm:'يعيّشك! أيّام ورا بعضها: {n}. كمّل هكّا', // Nice! {n} days in a row. Keep it up
  ivn:'يعيّشك على المشاركة! ناس عزمتهم وولّاو يستعملو: +{n}', // Thanks for sharing! People you invited who became active: +{n}
  ivc:'ناس جابهم الرابط متاعك: {n}', // Valid invites: {n}
  ivh:'شارك الرابط متاعك. الدعوة تتحسب كان الشخص الجديد يرجع في نهار آخر ولا يبعث تبليغ.', // Share your link. An invite counts when the new person comes back another day or sends a report.
};
