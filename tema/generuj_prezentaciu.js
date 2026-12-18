// Prezentácia k téme „cvičenie“ – Mobil ako osobný tréner.
const pptxgen = require("pptxgenjs");
const path = require("path");
const { applyTheme } = require(process.env.SKILL + "/scripts/apply_theme.js");

const SHOTS = process.env.SHOTS;
const OUT = process.argv[2];

const THEME = {
  name: "Trener",
  headFontFace: "Calibri",
  bodyFontFace: "Calibri",
  colors: {
    dk1: "1C1412", lt1: "FFFFFF", dk2: "4A3832", lt2: "F3EEEC",
    accent1: "E8572F", accent2: "FFB4A1", accent3: "2E7D5B", accent4: "7CFFB2",
    accent5: "8A6F68", accent6: "B3261E", hlink: "C2410C", folHlink: "8A6F68",
  },
};
const HEX = THEME.colors;

const pres = new pptxgen();
pres.layout = "LAYOUT_16x9"; // 10 x 5.625
pres.title = "Mobil ako osobný tréner";
pres.author = "Martin Záhorák";
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
const C = pres.SchemeColor;

pres.defineSlideMaster({
  title: "Titulna",
  background: { color: C.text1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.6, y: 1.5, w: 8.8, h: 1.3, fontSize: 44, bold: true, color: C.background1, valign: "bottom", margin: 0 }, text: "" } },
    { placeholder: { options: { name: "body", type: "body", x: 0.6, y: 2.95, w: 8.8, h: 1.6, fontSize: 18, color: C.accent2, valign: "top", margin: 0 }, text: "" } },
  ],
});
pres.defineSlideMaster({
  title: "Obsah",
  background: { color: C.background1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.5, y: 0.3, w: 9, h: 0.75, fontSize: 30, bold: true, color: C.text1, valign: "middle", margin: 0 }, text: "" } },
  ],
  slideNumber: { x: 9.2, y: 5.2, w: 0.5, h: 0.3, fontSize: 10, color: C.accent5 },
});

function card(s, x, y, w, h, fill, name) {
  s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: 0.12, fill: { color: fill }, line: { color: fill }, objectName: name });
}
function badge(s, x, y, label, name) {
  s.addShape(pres.shapes.OVAL, { x, y, w: 0.46, h: 0.46, fill: { color: C.accent1 }, line: { color: C.accent1 }, objectName: name });
  s.addText(label, { x, y, w: 0.46, h: 0.46, fontSize: 14, bold: true, color: C.background1, align: "center", valign: "middle", margin: 0, isTextBox: true });
}
function text(s, t, o) { s.addText(t, Object.assign({ isTextBox: true, margin: 0, color: C.text1, fontSize: 14, valign: "top" }, o)); }
const img = (f) => path.join(SHOTS, f);

// ---------- Úvod
pres.addSection({ title: "Úvod" });
let s = pres.addSlide({ masterName: "Titulna", sectionTitle: "Úvod" });
s.addText("Mobil ako osobný tréner", { placeholder: "title" });
s.addText([
  { text: "Mobilné technológie pri cvičení", options: { breakLine: true } },
  { text: "Martin Záhorák · Mobilné technológie 2026/2027 · UPTI UCM Trnava", options: { fontSize: 14, color: C.background2 } },
], { placeholder: "body" });
s.addNotes("Téma: ako telefón pomáha pri cvičení – senzory, kamera so strojovým učením, zdravotné dáta – a na čo si dať pozor. Na konci ukážka mojej appky STC.");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Úvod" });
s.addText("Prečo práve telefón", { placeholder: "title" });
card(s, 0.5, 1.3, 4.3, 1.75, C.background2, "Stat aeróbna");
text(s, "150–300 min", { x: 0.8, y: 1.45, w: 3.8, h: 0.8, fontSize: 40, bold: true, color: C.accent1 });
text(s, "stredne intenzívnej aktivity týždenne odporúča WHO dospelým", { x: 0.8, y: 2.3, w: 3.8, h: 0.6, fontSize: 14, color: C.text2 });
card(s, 0.5, 3.25, 4.3, 1.75, C.background2, "Stat posilňovanie");
text(s, "2 dni", { x: 0.8, y: 3.4, w: 3.8, h: 0.8, fontSize: 40, bold: true, color: C.accent1 });
text(s, "v týždni posilňovanie všetkých hlavných svalových skupín", { x: 0.8, y: 4.25, w: 3.8, h: 0.6, fontSize: 14, color: C.text2 });
text(s, [
  { text: "Telefón máme stále pri sebe", options: { bold: true, fontSize: 18, breakLine: true } },
  { text: "Má senzory pohybu, kamery, GPS a dosť výkonu na strojové učenie priamo v zariadení.", options: { bullet: true, breakLine: true } },
  { text: "Vie pripomenúť, počítať a hodnotiť – úlohy, ktoré inak robí tréner.", options: { bullet: true, breakLine: true } },
  { text: "Kliky doma nik nekontroluje – práve tu môže pomôcť kamera.", options: { bullet: true } },
], { x: 5.2, y: 1.4, w: 4.3, h: 3.5, fontSize: 15, paraSpaceAfter: 8 });
s.addNotes("WHO 2020: 150–300 minút stredne intenzívnej (alebo 75–150 minút intenzívnej) aeróbnej aktivity týždenne a posilňovanie aspoň 2 dni v týždni. Telefón tu nie je náhrada pohybu, ale pomocník.");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Úvod" });
s.addText("Čo telefón pri cvičení vie", { placeholder: "title" });
const caps = [
  ["Pohybové senzory", "krokomer, akcelerometer, gyroskop"],
  ["Kamera + ML", "rozpoznanie postoja tela v reálnom čase"],
  ["GPS", "trasa, tempo a vzdialenosť behu"],
  ["Hlas (TTS)", "tréner počíta a opravuje nahlas"],
  ["Notifikácie", "pripomienka, kým nesplníš cieľ"],
  ["Zdravotné dáta", "Health Connect, HealthKit"],
];
caps.forEach(([h, d], i) => {
  const x = 0.5 + (i % 3) * 3.05, y = 1.3 + Math.floor(i / 3) * 1.95;
  card(s, x, y, 2.85, 1.75, C.background2, "Karta " + h);
  badge(s, x + 0.25, y + 0.25, String(i + 1), "Odznak " + h);
  text(s, h, { x: x + 0.25, y: y + 0.85, w: 2.4, h: 0.35, fontSize: 17, bold: true });
  text(s, d, { x: x + 0.25, y: y + 1.2, w: 2.4, h: 0.45, fontSize: 13, color: C.text2 });
});
s.addNotes("Prehľad funkcií zariadenia, ktoré sa pri cvičení dajú využiť. Ďalej sa venujem krokomeru, kamere s rozpoznávaním postoja a zdravotným dátam.");

// ---------- Telefón ako senzor
pres.addSection({ title: "Senzory" });
s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Senzory" });
s.addText("Krokomer: senzor TYPE_STEP_COUNTER", { placeholder: "title" });
text(s, [
  { text: "Vracia počet krokov od posledného reštartu telefónu – appka si musí pamätať východziu hodnotu.", options: { bullet: true, breakLine: true } },
  { text: "Počíta, len kým je zaregistrovaný listener.", options: { bullet: true, breakLine: true } },
  { text: "Nie každý telefón ho má – treba to overiť a ukázať chybu.", options: { bullet: true, breakLine: true } },
  { text: "Od Androidu 10 treba oprávnenie ACTIVITY_RECOGNITION.", options: { bullet: true } },
], { x: 0.5, y: 1.35, w: 5.1, h: 3.4, fontSize: 16, paraSpaceAfter: 10 });
card(s, 6.0, 1.35, 3.5, 3.4, C.text1, "Health Connect");
text(s, "Android 14", { x: 6.3, y: 1.6, w: 3.0, h: 0.5, fontSize: 26, bold: true, color: C.accent2 });
text(s, "Health Connect (SDK extension 20+) počíta kroky priamo v zariadení – tiež zo senzora TYPE_STEP_COUNTER.", { x: 6.3, y: 2.2, w: 3.0, h: 1.3, fontSize: 14, color: C.background1 });
text(s, "Z praxe (úloha U9): po reštarte telefónu sa počítadlo vynuluje – treba to ošetriť.", { x: 6.3, y: 3.6, w: 3.0, h: 1.0, fontSize: 12, italic: true, color: C.background2 });
s.addNotes("Senzor je kompozitný – počíta systém, appka len číta. Hodnota je od reštartu, takže sa ukladá východzia hodnota a rieši sa reset. V U9 som krokomer použil na odhad krokov k autu.");

// ---------- Rozpoznávanie postoja
pres.addSection({ title: "Rozpoznávanie postoja" });
s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Rozpoznávanie postoja" });
s.addText("Rozpoznávanie postoja priamo v telefóne", { placeholder: "title" });
[["33", "bodov tela (BlazePose, ML Kit, MediaPipe)"], ["30+ fps", "BlazePose na telefóne Pixel 2"], ["19", "bodov tela v Apple Vision (2D)"]].forEach(([v, l], i) => {
  const x = 0.5 + i * 3.05;
  card(s, x, 1.3, 2.85, 1.65, C.background2, "Stat " + v);
  text(s, v, { x: x + 0.25, y: 1.45, w: 2.4, h: 0.75, fontSize: 38, bold: true, color: C.accent1 });
  text(s, l, { x: x + 0.25, y: 2.25, w: 2.4, h: 0.6, fontSize: 13, color: C.text2 });
});
text(s, [
  { text: "BlazePose (Google, 2020): ľahká sieť pre mobil – detektor nájde osobu, tracker sleduje body.", options: { bullet: true, breakLine: true } },
  { text: "ML Kit: dve knižnice – rýchla a presná. Rozpozná jednu osobu a tvár musí byť v zábere.", options: { bullet: true, breakLine: true } },
  { text: "Obraz sa spracuje v telefóne – nikam sa neposiela.", options: { bullet: true } },
], { x: 0.5, y: 3.2, w: 9.0, h: 1.9, fontSize: 15, paraSpaceAfter: 8 });
s.addNotes("BlazePose: arXiv 2006.10204, CVPR 2020 workshop. Verzia Full 6.9 MFLOP, Lite 2.7 MFLOP. ML Kit Pose Detection z neho vychádza. Na iOS je Apple Vision s 19 bodmi, prípadne 3D variant.");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Rozpoznávanie postoja" });
s.addText("Od bodov tela k počtu klikov", { placeholder: "title" });
const steps = [["Kamera", "snímky z prednej kamery"], ["ML Kit", "33 bodov tela"], ["Uhly", "lakeť, boky, koleno"], ["Stavový automat", "hore ≥ 155°, dole ≤ 95°"], ["Tréner", "počet a chyby nahlas"]];
steps.forEach(([h, d], i) => {
  const y = 1.25 + i * 0.78;
  badge(s, 0.5, y, String(i + 1), "Krok " + h);
  text(s, h, { x: 1.1, y: y - 0.02, w: 2.6, h: 0.3, fontSize: 16, bold: true });
  text(s, d, { x: 1.1, y: y + 0.27, w: 2.6, h: 0.3, fontSize: 13, color: C.text2 });
});
s.addImage({ path: img("13-kamera-dole.jpg"), x: 4.1, y: 1.3, w: 5.4, h: 5.4 * 1224 / 2720, rounding: false, altText: "Appka STC počas kliku – kostra tela a uhol v lakti 71°", objectName: "Screenshot dole" });
text(s, "STC na telefóne: dolná poloha kliku, lakeť 71°", { x: 4.1, y: 3.85, w: 5.4, h: 0.3, fontSize: 11, color: C.accent5 });
text(s, "Dva rôzne prahy (hysterézia) bránia tomu, aby šum detektora započítal jeden klik dvakrát.", { x: 4.1, y: 4.3, w: 5.4, h: 0.7, fontSize: 14, italic: true, color: C.text2 });
s.addNotes("Logika pracuje len s uhlami, nie s typmi ML Kit – dá sa testovať na syntetických dátach. Klik = z hornej polohy pod 95° a späť nad 155°.");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Rozpoznávanie postoja" });
s.addText("Kontrola formy", { placeholder: "title" });
const hdr = { bold: true, color: C.background1, fill: { color: C.text1 }, fontSize: 13 };
s.addTable([
  [{ text: "Chyba", options: hdr }, { text: "Ako ju spoznať", options: hdr }],
  ["Prepadnuté boky", "odklon bokov od priamky rameno – členok > 20°"],
  ["Málo dole", "návrat hore bez poklesu lakťa pod 95°"],
  ["Nevystreté ruky", "zdvih nad 125°, potom znova dole"],
  ["Mimo polohy kliku", "telo sklonené > 45° alebo koleno < 135°"],
], { x: 0.5, y: 1.3, w: 5.0, colW: [1.7, 3.3], fontSize: 13, color: C.text1, border: { type: "solid", pt: 0.5, color: "D9CFCC" }, rowH: 0.55, valign: "middle", objectName: "Tabuľka chýb" });
s.addImage({ path: img("07-kamera-prepadnute-boky.jpg"), x: 5.8, y: 1.3, w: 3.7, h: 3.7 * 1224 / 2720, altText: "STC hlási prepadnuté boky", objectName: "Screenshot boky" });
text(s, "Appka hlási chybu textom aj hlasom", { x: 5.8, y: 3.05, w: 3.7, h: 0.3, fontSize: 11, color: C.accent5 });
s.addNotes("Prahy som ladil na vlastných klikoch – napríklad kontrola kolena pribudla, keď sa počítali kliky na kolenách.");

// ---------- Dáta a súkromie
pres.addSection({ title: "Dáta a súkromie" });
s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Dáta a súkromie" });
s.addText("Zdravotné dáta: koniec Google Fit", { placeholder: "title" });
const tl = [["1. 5. 2024", "Google Fit API: žiadne nové registrácie"], ["Android 14", "Health Connect súčasťou systému, kroky v zariadení"], ["koniec 2026", "Google Fit API končí"]];
s.addShape(pres.shapes.LINE, { x: 0.8, y: 2.35, w: 6.1, h: 0, line: { color: C.accent5, width: 2 }, objectName: "Časová os" });
tl.forEach(([d, l], i) => {
  const x = 0.8 + i * 3.05;
  s.addShape(pres.shapes.OVAL, { x: x - 0.15, y: 2.2, w: 0.3, h: 0.3, fill: { color: C.accent1 }, line: { color: C.accent1 }, objectName: "Bod " + d });
  text(s, d, { x: x - 0.15, y: 1.5, w: 2.6, h: 0.45, fontSize: 20, bold: true, color: C.accent1 });
  text(s, l, { x: x - 0.15, y: 2.7, w: 2.6, h: 0.8, fontSize: 13, color: C.text2 });
});
text(s, [
  { text: "Android: Health Connect – jedno miesto, kam appky zapisujú a odkiaľ čítajú tréningy a kroky.", options: { bullet: true, breakLine: true } },
  { text: "iOS: HealthKit.", options: { bullet: true, breakLine: true } },
  { text: "Pre nové appky teda nie Google Fit, ale Health Connect.", options: { bullet: true } },
], { x: 0.5, y: 3.7, w: 9.0, h: 1.4, fontSize: 15, paraSpaceAfter: 6 });
s.addNotes("Google odporúča pre Android appky Health Connect; pre cloudové integrácie Google Health API. Fit REST API nemá priamu náhradu.");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Dáta a súkromie" });
s.addText("Súkromie a oprávnenia", { placeholder: "title" });
const priv = [
  ["Kamera", "pýtať sa až pri tréningu, vysvetliť prečo; ošetriť odmietnutie aj trvalé odmietnutie"],
  ["Pohyb", "ACTIVITY_RECOGNITION pre krokomer"],
  ["Notifikácie", "na Androide 13+ samostatné povolenie"],
  ["Spracovanie", "obraz aj body tela zostanú v telefóne"],
];
priv.forEach(([h, d], i) => {
  const x = 0.5 + (i % 2) * 4.6, y = 1.3 + Math.floor(i / 2) * 1.85;
  card(s, x, y, 4.4, 1.65, C.background2, "Súkromie " + h);
  badge(s, x + 0.25, y + 0.25, String(i + 1), "Odznak " + h);
  text(s, h, { x: x + 0.9, y: y + 0.28, w: 3.3, h: 0.4, fontSize: 17, bold: true });
  text(s, d, { x: x + 0.9, y: y + 0.72, w: 3.3, h: 0.8, fontSize: 13, color: C.text2 });
});
s.addNotes("Zdravotné a pohybové dáta sú citlivé. Najbezpečnejšie je spracovať ich v zariadení. Každé povolenie musí mať aj cestu, keď ho používateľ odmietne.");

// ---------- Ukážka a záver
pres.addSection({ title: "Ukážka a záver" });
s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Ukážka a záver" });
s.addText("Ukážka: STC – Smart Training Coach", { placeholder: "title" });
const ph = 3.45, pw = ph * 1224 / 2720;
s.addImage({ path: img("01-domov.png"), x: 0.5, y: 1.2, w: pw, h: ph, altText: "Domovská obrazovka STC", objectName: "Domov" });
s.addImage({ path: img("06-kamera-pocitanie.jpg"), x: 0.5 + pw + 0.3, y: 1.2, w: ph * 2720 / 1224 * 0.62, h: ph * 0.62, altText: "Tréning s kamerou", objectName: "Kamera" });
s.addImage({ path: img("14-zamok-aplikacie.jpg"), x: 9.5 - pw, y: 1.2, w: pw, h: ph, altText: "Zamknutá aplikácia Instagram", objectName: "Zámok" });
text(s, [
  { text: "Kamera + ML Kit počíta kliky a kontroluje formu", options: { bullet: true, breakLine: true } },
  { text: "hlasový tréner, história v SQLite", options: { bullet: true, breakLine: true } },
  { text: "denný cieľ: pripomienky a zámok vybraných aplikácií", options: { bullet: true } },
], { x: 0.5 + pw + 0.3, y: 3.5, w: 4.3, h: 1.3, fontSize: 14, paraSpaceAfter: 4 });
text(s, "Domov · tréning s kamerou · zámok aplikácie", { x: 0.5, y: 4.85, w: 9, h: 0.3, fontSize: 11, color: C.accent5 });
s.addNotes("Moja semestrálna appka. Flutter, Android. Ukážem počítanie na telefóne a zámok Instagramu, kým nie je splnený denný cieľ.");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Ukážka a záver" });
s.addText("Limity, na ktoré som narazil", { placeholder: "title" });
const lim = [
  ["Záber", "na výšku sa telo pri klikoch nezmestí – tréning je na šírku"],
  ["Šum detektora", "pri rovnom tele raz odklon bokov −24° – prah 20° je blízko šumu"],
  ["Jedna osoba", "ML Kit sleduje len jedného človeka, tvár musí byť vidieť"],
  ["Systém", "reštart TTS enginu prepol hlas do angličtiny – treba ho kontrolovať"],
];
lim.forEach(([h, d], i) => {
  const y = 1.25 + i * 0.95;
  card(s, 0.5, y, 9.0, 0.8, i % 2 ? C.background1 : C.background2, "Limit " + h);
  text(s, h, { x: 0.75, y: y + 0.22, w: 2.2, h: 0.4, fontSize: 16, bold: true, color: C.accent1 });
  text(s, d, { x: 3.0, y: y + 0.24, w: 6.3, h: 0.4, fontSize: 14 });
});
s.addNotes("Všetko zistené pri skúšaní na telefóne, nie v testoch. Syntetické testy nezachytia šum skutočného detektora.");

s = pres.addSlide({ masterName: "Titulna", sectionTitle: "Ukážka a záver" });
s.addText("Zhrnutie", { placeholder: "title" });
s.addText([
  { text: "Telefón vie pri cvičení počítať, hodnotiť formu aj motivovať – bez servera.", options: { bullet: true, breakLine: true } },
  { text: "Rozpoznávanie postoja v reálnom čase je dnes dostupné cez ML Kit / MediaPipe.", options: { bullet: true, breakLine: true } },
  { text: "Kľúčové je skúšať na skutočnom pohybe a rešpektovať súkromie.", options: { bullet: true } },
], { placeholder: "body", fontSize: 18, paraSpaceAfter: 8 });
s.addNotes("Otázky?");

s = pres.addSlide({ masterName: "Obsah", sectionTitle: "Ukážka a záver" });
s.addText("Zdroje", { placeholder: "title" });
const src = [
  ["WHO: Physical activity – fact sheet", "https://www.who.int/europe/news-room/fact-sheets/item/physical-activity"],
  ["Bazarevsky a kol.: BlazePose: On-device Real-time Body Pose tracking (2020)", "https://arxiv.org/abs/2006.10204"],
  ["Google Research: On-device, Real-time Body Pose Tracking with MediaPipe BlazePose", "https://research.google/blog/on-device-real-time-body-pose-tracking-with-mediapipe-blazepose/"],
  ["Google ML Kit: Pose detection", "https://developers.google.com/ml-kit/vision/pose-detection"],
  ["Google: MediaPipe Pose landmarker", "https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker"],
  ["Apple: Detecting human body poses in images", "https://developer.apple.com/documentation/vision/detecting-human-body-poses-in-images"],
  ["Android: Motion sensors", "https://developer.android.com/develop/sensors-and-location/sensors/sensors_motion"],
  ["Android: Use Sensor Manager to measure steps", "https://developer.android.com/health-and-fitness/fitness/basic-app/read-step-count-data"],
  ["Android: Health Connect – Track steps", "https://developer.android.com/health-and-fitness/health-connect/features/steps"],
  ["Android: Google Fit migration FAQ", "https://developer.android.com/health-and-fitness/health-connect/migration/fit/faq"],
];
text(s, src.map(([t, u], i) => ({ text: `${i + 1}. ${t} – ${u}`, options: { breakLine: i < src.length - 1, hyperlink: { url: u } } })),
  { x: 0.5, y: 1.2, w: 9.0, h: 3.9, fontSize: 11, color: C.text2, paraSpaceAfter: 4 });
s.addNotes("Všetky zdroje overené 18. 12. 2026.");

(async () => {
  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("ok", OUT);
})();
