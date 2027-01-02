import { ask, longDate } from "./ask.js";

const WORDS = {
  en: {
    other: "عربي",
    title: "Dibs Plus, for free",
    what: "Somebody gave you a code. To use it, your Dibs needs to be found first.",
    step1: "Open Dibs, then Progress, then Settings.",
    step2: "Open About and tap Your ID. That copies it.",
    step3: "Come back here and paste it.",
    id: "Your ID",
    code: "Your code",
    get: "Get Plus",
    done: "Plus is yours",
    until: (date) => `Until ${date}. It ends by itself, and you never pay for it.`,
    forever: "For good. You never pay for it.",
    open: "Close Dibs and open it again. It can take a few minutes to show.",
    gone: "This code doesn't work. Check how it is written.",
    used: "You already used this code.",
    full: "This code was used up by others.",
    nobody: "No Dibs has this ID. Copy it again from About.",
    user: "That isn't an ID from Dibs. Copy it from About and paste all of it.",
    busy: "Too many codes were tried today. Try again tomorrow.",
    failed: "That didn't work. Please try again.",
  },
  ar: {
    other: "English",
    title: "دبس بلس، مجاناً",
    what: "أعطاك أحدهم رمزاً. لاستخدامه نحتاج أولاً إلى معرّف تطبيقك.",
    step1: "افتح دبس، ثم التطور، ثم الإعدادات.",
    step2: "افتح «عن التطبيق» واضغط «معرّفك» ليُنسخ.",
    step3: "ارجع إلى هنا والصقه.",
    id: "معرّفك",
    code: "رمزك",
    get: "احصل على بلس",
    done: "بلس صار لك",
    until: (date) => `حتى ${date}. ينتهي من نفسه ولا تدفع شيئاً.`,
    forever: "للأبد، ولا تدفع شيئاً.",
    open: "أغلق دبس وافتحه من جديد. قد يحتاج بضع دقائق ليظهر.",
    gone: "هذا الرمز لا يعمل. تأكد من كتابته.",
    used: "استخدمت هذا الرمز من قبل.",
    full: "استُخدم هذا الرمز بالكامل.",
    nobody: "لا يوجد دبس بهذا المعرّف. انسخه مرة أخرى من «عن التطبيق».",
    user: "هذا ليس معرّفاً من دبس. انسخه من «عن التطبيق» والصقه كاملاً.",
    busy: "جُرّبت رموز كثيرة اليوم. حاول غداً.",
    failed: "لم ينجح ذلك. حاول مرة أخرى.",
  },
};
const $ = (id) => document.getElementById(id);
let language = navigator.language.startsWith("ar") ? "ar" : "en";
let problem = null;
let end = null;

function say() {
  const words = WORDS[language];
  document.documentElement.lang = language;
  document.documentElement.dir = language === "ar" ? "rtl" : "ltr";
  document.title = words.title;
  for (const place of document.querySelectorAll("[data-say]")) {
    place.textContent = words[place.dataset.say];
  }
  $("language").textContent = words.other;
  $("language").lang = language === "ar" ? "en" : "ar";
  $("problem").textContent = problem
    ? words[problem === "code" ? "gone" : problem] ?? words.failed
    : "";
  if (end) {
    const date = longDate(end, language);
    $("until").textContent = date ? words.until(date) : words.forever;
  }
}

$("language").onclick = () => {
  language = language === "ar" ? "en" : "ar";
  say();
};
$("code").value = new URLSearchParams(location.search).get("code") ?? "";
$("form").onsubmit = async (event) => {
  event.preventDefault();
  const button = event.submitter ?? $("form").querySelector("button");
  button.disabled = true;
  problem = null;
  say();
  try {
    end = (await ask({
      do: "redeem",
      code: $("code").value,
      user: $("user").value,
    })).ends_at;
    $("before").hidden = true;
    $("after").hidden = false;
    $("after").focus();
  } catch (e) {
    problem = e.message;
  }
  button.disabled = false;
  say();
};
say();
