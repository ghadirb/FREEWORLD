extends RefCounted
## متن راهنمای درون‌برنامه و مراحل آموزش (فارسی/انگلیسی).
## فقط دربارهٔ چیزهایی نوشته شده که در بازی وجود دارند؛ هر قابلیت تازه باید اینجا هم یک بند بگیرد.

const Loc = preload("res://scripts/client/loc.gd")

## راهنمای هر بخش: [شناسه، عنوان، متن]
const TOPICS_FA := [
	["start", "شروع و جهان‌ها", "• «بازی تک‌نفره (آفلاین)» جهان انتخاب‌شده را بدون اینترنت باز می‌کند.\n• با «‹ ›» بین جهان‌ها جابه‌جا شوید، نام بنویسید و «جهان جدید» را بزنید. «حذف» را دو بار لمس کنید تا جهان پاک شود.\n• هر جهان جدا ذخیره می‌شود و پیشرفت شما با خروج از بازی از بین نمی‌رود.\n• «حالت خلاقانه» ساخت و ابزار را رایگان می‌کند؛ بدون آن باید منابع و سکه جمع کنید."],
	["controls", "کنترل‌ها", "لمسی: جوی‌استیک سمت چپ برای حرکت، کشیدن روی صفحه برای چرخاندن دوربین، دو انگشت برای زوم، لمس ساختمان برای دیدن اطلاعات.\nرایانه: WASD حرکت، راست‌کلیک و کشیدن چرخش، چرخ ماوس زوم، M یا Tab تغییر حالت، Q/E چرخش."],
	["modes", "حالت زندگی و نمای شهر", "در «حالت زندگی» خودِ شخصیت را در جهان هدایت می‌کنید. دکمهٔ تغییر حالت شما را به «نمای شهر» می‌برد؛ نمایی از بالا برای دیدن کل شهر و برنامه‌ریزی. هر دو حالت یک جهان و یک اطلاعات را نشان می‌دهند."],
	["build", "ساخت‌وساز", "دکمهٔ «ساخت» را بزنید، نوع ساختمان یا بلوک را از نوار پایین انتخاب کنید و روی زمین لمس کنید. ساختمان‌های شما به نام خودتان ثبت می‌شوند. با «تخریب» می‌توانید ساختمان خودتان را بردارید و بخشی از هزینه برمی‌گردد. «ابزارها» کلنگ، بیل و ابزارهای دیگر را دارد."],
	["economy", "پول، کیف و کار", "سکه‌ها بالای صفحه دیده می‌شوند. در «کیف» وسایل و مواد شما هست و می‌توانید برای بازیکن دیگر پیشنهاد معامله بفرستید. با مزرعه، معدن، ماهیگیری، شکار و کارهای شهر درآمد دارید و هزینهٔ ساخت و خرید را می‌پردازید. قیمت‌ها در شهر مشترک‌اند."],
	["creation", "خلقت و جهان‌سازی", "دکمهٔ «خلقت» ابزار جهان‌ساز است: درخت، سنگ، حیوان، آتش، کوه، دریاچه، جزیره، صاف کردن زمین، کشور و رویدادهای جهان مثل قحطی و طاعون. روی زمین لمس کنید تا اثر بگذارد. این ابزارها فقط برای مدیر جهان‌اند؛ در جهان تک‌نفره خودتان مدیر هستید."],
	["characters", "شخصیت‌های هوشمند", "دکمهٔ «شخصیت‌ها» شخصیت مستقل می‌سازد: حیله‌گر، رقیب، مرموز، معامله‌گر یا جنگجو. این شخصیت‌ها خودشان هدف می‌گیرند، منابع جمع می‌کنند، می‌سازند، تجارت می‌کنند و دوست یا دشمن می‌شوند؛ همه بدون اینترنت و روی گوشی شما کار می‌کند."],
	["games", "بازی‌ساز و مسابقه", "«🎮 بازی‌ساز» میدان‌هایی با قوانین خودتان می‌سازد (سکه‌یاب و پارکور) تا دیگران در آن بازی کنند. «سکه‌یاب» یک بازی کوتاه با امتیاز است و «مسابقه» رقابت‌های گروهی را اجرا می‌کند. از صفحهٔ اصلی هم می‌توانید مستقیم وارد بازی‌ساز شوید."],
	["travel", "وسایل نقلیه و سفر", "قایق، اسب، ماشین، قطار و پرواز از دکمه‌های کناری فعال می‌شوند. در جهان معمولی بعضی‌ها سکه می‌خواهند و پرواز فقط در حالت خلاقانه است. «🚀 فضا» به شما اجازه می‌دهد موشک بسازید و به سیاره‌ها و جهان‌های دیگر سفر کنید."],
	["multi", "بازی چندنفره", "بدون اینترنت: «میزبانی بازی» را بزنید و هات‌اسپات گوشی را روشن کنید (یا همه به یک Wi‑Fi وصل شوند). دیگران همان بازی را از ستون «بازی‌های پیدا‌شده» می‌بینند و لمس می‌کنند. اگر پیدا نشد، آدرس میزبان را دستی بزنید. میزبان باید برنامه را باز و صفحه را روشن نگه دارد."],
	["book", "کتاب و ماجراجویی", "«📖 کتاب» ثبت ماجراها، گونه‌ها و داستان‌های جهان شماست. با گشتن در طبیعت، ماهیگیری، شکار و کاوش چیزهای تازه‌ای به آن اضافه می‌شود."],
	["settings", "تنظیمات، زبان و کیفیت", "در «منو» زبان (فارسی/انگلیسی)، پنج سطح کیفیت و صدا را عوض کنید. اگر گوشی شما ضعیف است «کم» را انتخاب کنید تا روان‌تر شود. «کمد لباس» ظاهر شخصیت و «فروشگاه» بسته‌های اختیاری ظاهر را دارد؛ چیزی که قدرت بدهد فروخته نمی‌شود."],
]

const TOPICS_EN := [
	["start", "Starting and worlds", "• \"Solo (offline)\" opens the selected world with no internet.\n• Use \"‹ ›\" to switch worlds, type a name and press New world. Tap Delete twice to erase a world.\n• Every world is saved separately; your progress stays when you quit.\n• Creative mode makes building and tools free; otherwise you gather resources and coins."],
	["controls", "Controls", "Touch: left joystick to move, drag the screen to turn the camera, two fingers to zoom, tap a building for info.\nDesktop: WASD to move, right-click drag to turn, mouse wheel to zoom, M or Tab to switch mode, Q/E to rotate."],
	["modes", "Life mode and city view", "In Life mode you steer your character through the world. The mode button takes you to City view, a top-down look for planning. Both show the same world and data."],
	["build", "Building", "Press Build, pick a building or block from the bottom bar and tap the ground. Your buildings are registered to you. Demolish removes your own building and refunds part of the cost. Tools holds the pickaxe, shovel and more."],
	["economy", "Money, bag and work", "Coins show at the top. Your bag holds items and materials, and you can send trade offers to other players. Farming, mining, fishing, hunting and city jobs earn income; building and buying cost coins. Prices are shared across the city."],
	["creation", "Create and world building", "The Create button is the world builder: trees, rocks, animals, fire, mountains, lakes, islands, flattening, kingdoms and world events like famine and plague. Tap the ground to apply. These are admin tools; in your own solo world you are the admin."],
	["characters", "Smart characters", "The Characters button creates independent characters: schemer, rival, mysterious, trader or warlord. They set their own goals, gather resources, build, trade and become friends or enemies, all offline on your phone."],
	["games", "Game creator and races", "\"Game creator\" builds arenas with your own rules (coin hunt and parkour) for others to play. Coin Hunt is a short scored game and Race runs group races. You can also enter the game creator from the main screen."],
	["travel", "Vehicles and travel", "Boat, horse, car, train and flight are switched on from the side buttons. In normal worlds some cost coins and flying is Creative only. Space lets you build a rocket and travel to other planets and worlds."],
	["multi", "Multiplayer", "Offline: press Host game and turn on your phone hotspot (or join the same Wi‑Fi). Others see your game under \"Games found\" and tap it. If it doesn't appear, type the host address by hand. The host must keep the app open and the screen on."],
	["book", "Book and adventure", "The Book records the adventures, species and stories of your world. Exploring nature, fishing, hunting and mining adds new entries."],
	["settings", "Settings, language and quality", "In Menu you can change language, pick one of five quality levels and toggle sound. On a weak phone choose Low for smoother play. Wardrobe changes your look and Shop has optional cosmetic packs; nothing that gives power is sold."],
]

## آموزش بار اول (صفحهٔ اصلی): [عنوان، متن]
const TUTORIAL_FA := [
	["به جهان آزاد خوش آمدید", "اینجا یک جهان سه‌بعدی باز است؛ بدون مأموریت اجباری. می‌سازید، زندگی می‌کنید، تجارت می‌کنید یا جهان را از نو می‌آفرینید. همه‌چیز بدون اینترنت کار می‌کند."],
	["شروع کنید", "نام خود را بنویسید و «بازی تک‌نفره» را بزنید. اگر می‌خواهید بدون محدودیت امتحان کنید، پیش از شروع «حالت خلاقانه» را روشن کنید. می‌توانید چند جهان جدا داشته باشید."],
	["حرکت و ساخت", "جوی‌استیک چپ شما را می‌برد و کشیدن روی صفحه دوربین را می‌چرخاند. «ساخت» را بزنید، یک بلوک انتخاب کنید و روی زمین لمس کنید."],
	["دکمه‌های کنار صفحه", "دکمه‌های سمت راست بازی همه‌کاره‌اند: ابزارها، کیف، خلقت، شخصیت‌ها، بازی‌ساز، وسایل نقلیه، فضا و منو. ستون را بالا و پایین بکشید تا بقیه را ببینید."],
	["راهنما همیشه هست", "هر زمان کمک خواستید در صفحهٔ اصلی یا «منو» ی داخل بازی دکمهٔ «راهنما» را بزنید. برای دیدن دوبارهٔ این آموزش هم همان‌جا «آموزش» هست. بازی خوبی داشته باشید!"],
]

const TUTORIAL_EN := [
	["Welcome to FREEWORLD", "An open 3D world with no forced missions. Build, live, trade or reshape the world. Everything works offline."],
	["Get started", "Type your name and press Solo. To try everything freely, switch on Creative mode before you start. You can keep several separate worlds."],
	["Move and build", "The left joystick moves you and dragging the screen turns the camera. Press Build, pick a block and tap the ground."],
	["The side buttons", "The buttons on the right do a lot: tools, bag, create, characters, game creator, vehicles, space and menu. Scroll the column to see them all."],
	["Help is always there", "Press Help on the main screen or in the in-game Menu whenever you need it. The Tutorial button there replays this tour. Have fun!"],
]


static func topics() -> Array:
	return TOPICS_FA if Loc.lang == "fa" else TOPICS_EN


static func tutorial() -> Array:
	return TUTORIAL_FA if Loc.lang == "fa" else TUTORIAL_EN
