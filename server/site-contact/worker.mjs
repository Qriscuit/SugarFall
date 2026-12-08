const SUPPORT_EMAIL = "support@sungati.com";
const PREVIOUS_EMAIL = "sungatientertainment@gmail.com";
const HOSTS = new Set(["sungati.com", "www.sungati.com"]);
const CONTACT_ARROW = "#contact a.contact-arrow";
const CONTACT_EMAIL = "#contact .email-row a";
const OLD_COPY_LINE = "await navigator.clipboard.writeText('" + PREVIOUS_EMAIL + "');";
const NEW_COPY_LINE = "await navigator.clipboard.writeText('" + SUPPORT_EMAIL + "');";

function contactLink(updateVisibleText) {
  return {
    element(link) {
      if (link.getAttribute("href") !== "mailto:" + PREVIOUS_EMAIL) return;
      link.setAttribute("href", "mailto:" + SUPPORT_EMAIL);
      if (updateVisibleText) link.setInnerContent(SUPPORT_EMAIL);
    },
  };
}

function updatedSiteScript(source) {
  // Exact homepage routes may omit query strings. The site script also updates
  // visible contact details when a query-string variant reaches the origin.
  const updateContact = [
    "{",
    "  const oldEmailLink = " + JSON.stringify("mailto:" + PREVIOUS_EMAIL) + ";",
    "  const newEmailLink = " + JSON.stringify("mailto:" + SUPPORT_EMAIL) + ";",
    "  const contactArrow = document.querySelector(" + JSON.stringify(CONTACT_ARROW) + ");",
    "  const contactEmail = document.querySelector(" + JSON.stringify(CONTACT_EMAIL) + ");",
    '  if (contactArrow?.getAttribute("href") === oldEmailLink) contactArrow.setAttribute("href", newEmailLink);',
    '  if (contactEmail?.getAttribute("href") === oldEmailLink) {',
    '    contactEmail.setAttribute("href", newEmailLink);',
    "    contactEmail.textContent = " + JSON.stringify(SUPPORT_EMAIL) + ";",
    "  }",
    "}",
    "",
  ].join("\n");
  return source.replace(OLD_COPY_LINE, NEW_COPY_LINE) + "\n" + updateContact;
}

export default {
  async fetch(request) {
    const { hostname, pathname } = new URL(request.url);
    const supportedPath = pathname === "/" || pathname === "/script.js";
    if (!HOSTS.has(hostname) || !supportedPath || !["GET", "HEAD"].includes(request.method)) {
      return fetch(request);
    }

    // A same-zone fetch from these Routes goes to the original Custom Domain
    // asset Worker, rather than invoking this Worker a second time.
    const requestHeaders = new Headers(request.headers);
    for (const header of ["if-none-match", "if-modified-since", "range", "if-range"]) {
      requestHeaders.delete(header);
    }
    requestHeaders.set("accept-encoding", "identity");
    const source = await fetch(new Request(request, { headers: requestHeaders }));
    const contentType = source.headers.get("content-type") || "";
    const isHomepage = pathname === "/" && contentType.includes("text/html");
    const isSiteScript = pathname === "/script.js" && contentType.includes("javascript");
    if (source.status !== 200 || (!isHomepage && !isSiteScript)) return source;

    const headers = new Headers(source.headers);
    for (const header of ["etag", "last-modified", "content-length", "content-encoding"]) {
      headers.delete(header);
    }
    if (request.method === "HEAD") return new Response(null, { status: source.status, headers });

    if (isHomepage) {
      const transformed = new HTMLRewriter()
        .on(CONTACT_ARROW, contactLink(false))
        .on(CONTACT_EMAIL, contactLink(true))
        .transform(source);
      return new Response(transformed.body, { status: source.status, headers });
    }

    // script.js is the studio's own small (4 KB) static asset.
    const script = updatedSiteScript(await source.text());
    return new Response(script, { status: source.status, headers });
  },
};
