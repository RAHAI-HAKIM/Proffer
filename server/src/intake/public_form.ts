export function renderPublicIntakeForm(scriptNonce: string): string {
  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="referrer" content="no-referrer">
  <title>Contact Proffer</title>
  <style>
    :root { color-scheme: light; font-family: system-ui, sans-serif; color: #20251f; background: #f6f5f0; }
    * { box-sizing: border-box; }
    body { margin: 0; padding: 24px 16px; }
    main { max-width: 520px; margin: 6vh auto; padding: 28px; border: 1px solid #e5e3dc; border-radius: 20px; background: white; box-shadow: 0 12px 40px #20251f12; }
    h1 { margin: 0 0 8px; font-size: 1.7rem; }
    p { line-height: 1.5; color: #62685f; }
    label { display: block; margin-top: 16px; font-weight: 600; }
    input, textarea { display: block; width: 100%; margin-top: 6px; padding: 12px; border: 1px solid #d7d8d1; border-radius: 10px; font: inherit; }
    textarea { min-height: 96px; resize: vertical; }
    button { width: 100%; margin-top: 20px; padding: 13px 16px; border: 0; border-radius: 12px; background: #30483b; color: white; font: inherit; font-weight: 700; cursor: pointer; }
    button:disabled { opacity: .6; cursor: wait; }
    #status { min-height: 1.5em; margin-bottom: 0; }
  </style>
</head>
<body>
  <main>
    <h1>Tell us about your project</h1>
    <p>Share a few details and we’ll be in touch.</p>
    <form id="intake-form">
      <label>Name<input name="name" autocomplete="name" maxlength="120" required></label>
      <label>Email<input name="email" type="email" autocomplete="email" maxlength="254" required></label>
      <label>Phone<input name="phone" type="tel" autocomplete="tel" maxlength="32" required></label>
      <label>Service or project<input name="service" maxlength="120" required></label>
      <label>Note (optional)<textarea name="note" maxlength="2000"></textarea></label>
      <button id="submit" type="submit">Send request</button>
    </form>
    <p id="status" role="status" aria-live="polite"></p>
  </main>
  <script nonce="${scriptNonce}">
    const form = document.getElementById("intake-form");
    const button = document.getElementById("submit");
    const status = document.getElementById("status");
    const shareToken = window.location.hash.slice(1);
    const storageKey = "proffer-intake:" + shareToken;
    let submissionId;

    try {
      submissionId = sessionStorage.getItem(storageKey);
      if (!submissionId) {
        submissionId = crypto.randomUUID();
        sessionStorage.setItem(storageKey, submissionId);
      }
    } catch {
      status.textContent = "This browser cannot securely prepare the form. Try another browser.";
      form.querySelectorAll("input, textarea, button").forEach((field) => field.disabled = true);
    }

    if (!/^[A-Za-z0-9_-]{43}$/.test(shareToken)) {
      status.textContent = "This intake link is invalid. Ask the sender for a new link.";
      form.hidden = true;
    }

    form.addEventListener("submit", async (event) => {
      event.preventDefault();
      if (!submissionId || !/^[A-Za-z0-9_-]{43}$/.test(shareToken)) return;
      button.disabled = true;
      status.textContent = "Sending…";
      const values = new FormData(form);
      const body = {
        shareToken,
        submissionId,
        name: values.get("name"),
        email: values.get("email"),
        phone: values.get("phone"),
        service: values.get("service"),
        note: values.get("note")
      };
      try {
        const endpoint = window.location.pathname.replace(/\\/intake-form\\/?$/, "/intake");
        const response = await fetch(endpoint, {
          method: "POST",
          headers: { "Content-Type": "application/json", "Accept": "application/json" },
          body: JSON.stringify(body)
        });
        if (response.ok) {
          form.reset();
          status.textContent = "Thank you. Your request has been sent.";
          try {
            sessionStorage.removeItem(storageKey);
            submissionId = crypto.randomUUID();
            sessionStorage.setItem(storageKey, submissionId);
          } catch {
            submissionId = undefined;
          }
        } else if (response.status === 401 || response.status === 404) {
          status.textContent = "This intake link has expired. Ask the sender for a new link.";
        } else if (response.status === 409) {
          status.textContent = "This submission may already have been received. Please contact the sender if you need to update it.";
        } else {
          status.textContent = "We couldn’t send your request. Please try again.";
        }
      } catch {
        status.textContent = "Connection failed. Please retry; your submission will not be duplicated.";
      } finally {
        button.disabled = !submissionId;
      }
    });
  </script>
</body>
</html>`;
}
