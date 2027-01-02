/** Asks the function dibs-admin. Throws its error code, or `failed`. */
export async function ask(body, key) {
  let answer;
  try {
    const response = await fetch("/api", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        ...(key && { Authorization: `Bearer ${key}` }),
      },
      body: JSON.stringify(body),
    });
    answer = await response.json();
    if (response.ok) return answer;
  } catch {
    throw new Error("failed");
  }
  throw new Error(answer.error ?? "failed");
}

/** Null when it is so far away that it means forever. */
export function longDate(date, language = "en") {
  const day = new Date(date);
  if (day.getFullYear() > new Date().getFullYear() + 50) return null;
  return new Intl.DateTimeFormat(`${language}-u-nu-latn-ca-gregory`, {
    dateStyle: "long",
  }).format(day);
}
