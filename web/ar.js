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
  l1:'أنهي خط؟', // Which line?
  l2:'في أنهي محطة؟', // Which station?
  l2s:'وين واقف؟', // Where is it stopped?
  l3:'لأنهي اتجاه يمشي؟', // Which direction?
  l3s:'أنهي اتجاه واقف؟', // Which direction is stopped?
  ok:'يعيشك! الكل يشوف تبليغك', // Thanks! Everyone can see it
  slow:'استنّى شوية قبل تبليغ جديد', // Please wait a bit
  err:'صار مشكل، عاود جرّب', // Problem, try again
  chk:'لحظة، نتأكّدو…', // Checking…
  bth:'ما نجّمناش نتأكّدو إنّك إنسان. طفّي الـVPN ولا مانع الإعلانات وعاود جرّب', // Couldn’t verify you’re human. Turn off VPN or ad blocker, then try aga…

  // ===== "I'M WAITING HERE" button and counter =====
  wtb:'نستنّى هنا', // I’m waiting here
  wty:'تستنّى هنا', // You’re waiting here
  wtq:'مازلت تستنّى؟ اضغط', // Still waiting? Tap
  wtc:'{n} يستنّاو', // {n} waiting
  wtd:'تمّ ✓', // Counted for 15 min
  wtx:'تمسّح', // Removed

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
  rm:'امسح', // Remove
  rmq:'متأكد؟', // Sure?
  rmd:'تمسّح', // Removed
  rml:'ما تنجّمش تمسحو: ناس شافوه غالط', // Can’t remove: others marked it wrong
  rmg:'تمسّح قبل', // Already gone
  vrm:'تمسّح صوتك', // Vote removed

  // ===== LEADERBOARD =====
  lbt:'أحسن المبلّغين', // Top riders
  lw:'الأسبوع هذا', // This week
  ll:'الأسبوع الفايت', // Last week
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
  lsm:'كيما المرة الفايتة', // Same as last time

  // ===== THANKS, SHARE, BLOCKED, LAST UPDATE =====
  mc:'{n} من الركّاب أكّدو تبليغاتك. يعيشك على التعاون!', // {n} riders confirmed your reports. Thanks!
  mh:'عاونت الركّاب {n} مرّة', // You have helped riders {n} times
  shb:'شارك الموقع', // Share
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
  fbp:[ // [icon, text]
    ['ش','ن'],
    ['ش','ن'],
    ['ا','ك'],
  ],
  fbh:'الرسالة تتبعث بلا إسم ولا حساب، ومعاها برك نسخة التطبيق وحجم الشاشة. نقراوها كلّها أما ما نجاوبوش.', // Sent without a name or account, with only the app version and screen s…
  fbs:'ابعث', // Send
  fbo:'يعطيك الصحة، وصلتنا رسالتك', // Thanks, message received
  fbe:'اكتب جملة على الأقل', // Write at least a sentence

  // ===== "HOW DOES IT WORK?" sheet and disclaimer =====
  hwt:'كيفاش يخدم؟', // How it works
  hwx:'فهمت', // Got it
  hwi:[ // [icon, text]
    ['eye','الركّاب هوما اللي يبلّغو. ما فماش GPS في المترو، والمعلومة تجي من تبليغات الناس.'],
    ['tram','كل اتجاه يورّي آخر تبليغ، مثلا «قبل 5 د، باردو». وقايمة المحطات (تحت) تورّي كل التبليغات الأخيرة، وديما تخلّي آخر 3. اللي عليه دايرة هو الأحدث، والأقدم يولي باهت.'],
    ['clock','التبليغ يبقى طازج 45 دقيقة، وبعدها يولي باهت: معناها آخر معلومة معروفة موش الحالة توّا.'],
    ['barrier','«المترو واقف» تبقى 15 دقيقة، وكل تأكيد يطوّلها. تختار الاتجاه اللي واقف (ولا الزوز). وتتنحّى كان شافو مترو يمشي في نفس المحطة وفي نفس الاتجاه، ولا كان الركّاب قالو «رجع يخدم».'],
    ['check','تنجم تأكّد ولا ترفض أي تبليغ بـ {y} / {n}. التبليغات الغالطة تتخبّى. وكان بلّغو في نفس المحطة ونفس الاتجاه في دقايق قليلة، التبليغ الثاني يتحسب تأكيد للأول، والمترو الواقف يبقى تبليغ واحد برك.'],
    ['trash','تبليغتك تتعلّم بـ «تبليغتك» وتنجم تمسحها (اضغط «امسح» زوز مرّات). كان ناس شافوها غالطة ما تنجّمش تمسحها.'],
    ['tram','في «وسائل نقل أخرى» تلقى الحافلة 4C (توّا من باب سعدون لين خير الدين برك)، وتخدم بنفس الطريقة.'],
    ['bulb','كان ما تلقى حتى تبليغ، ما معناهاش المترو واقف. ممكن برك حتى واحد ما بلّغ.'],
  ],
  dis:'المعلومات متاع الركّاب اللي يبلّغو: موش رسمية وممكن تكون غالطة. الموقع موش تابع لشركة نقل تونس. ما فماش حسابات: نخزّنو برك معرّف عشوائي للجهاز والأيام اللي حلّيت فيها الموقع (من غير عنوان IP).', // Community-reported information: not official and may be inaccurate. Th…

  // ===== "WHAT'S NEW?" sheet (edit together with NEWV in app.js) =====
  nwt:'شنوّة الجديد؟', // What’s new
  nwi:[ // [icon, text]
    ['tram','جديد: «وسائل نقل أخرى». الحافلة 4C رجعت مؤقتا تعوّض المترو في الأشغال، من باب سعدون لين خير الدين برك. تشوف وتبلّغ كيما في المترو.'],
    ['barrier','تنجم تبلّغ على الاتجاهين مع بعضهم، وفي «المترو واقف» توّا تختار الاتجاه.'],
    ['trash','تبليغتك تنجم تمسحها، وصوتك تنجم ترجّعو كان تضغط عليه مرّة أخرى. وتنجم تبعث رسالة للمطوّرين.'],
    ['check','صلّحنا الخط 1 (زدنا فرحات حشاد وتونس البحرية) وزدنا قرطاج سلامبو في TGM.'],
  ],

  // ===== INSTALL APP =====
  inst:'ثبّت التطبيق', // Install app
  ios:'آيفون: مشاركة ثم «إضافة إلى الشاشة الرئيسية»', // iPhone: Share, then “Add to Home Screen”
};
