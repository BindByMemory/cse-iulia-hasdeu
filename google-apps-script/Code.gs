/** CȘE Hub – generator pentru două adeverințe colective.
 * Deploy as Web app: Execute as Me; access: Anyone.
 * Template: Google Doc based on the official model. The script replaces
 * the date/number/role text and rebuilds the annex table from submitted rows.
 */
function doPost(e) {
  try {
    var payload = JSON.parse((e && e.parameter && e.parameter.payload) || "{}");
    validatePayload_(payload);
    var templateId = extractId_(payload.templateUrl);
    var template = DriveApp.getFileById(templateId);
    var folderIt = template.getParents();
    var folder = folderIt.hasNext() ? folderIt.next() : DriveApp.getRootFolder();
    var results = [];
    [
      { key: "delegate", label: "Delegați", role: "delegați" },
      { key: "observer", label: "Observatori", role: "observatori" }
    ].forEach(function(kind) {
      var rows = payload.attendees.filter(function(person) { return person.capacity === kind.key; });
      if (!rows.length) return;
      var stamp = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "yyyyMMdd-HHmm");
      var copy = template.makeCopy("Adeverință colectivă – " + kind.label + " – " + stamp, folder);
      var doc = DocumentApp.openById(copy.getId());
      var body = doc.getBody();
      var dateText = payload.eventDate;
      var dateLong = payload.eventDateLong || dateText;
      var number = payload.documentNumber || "Nr. ____/" + dateText;
      body.replaceText("Nr\\. xxx/dd\\.mm\\.yyyy", number);
      body.replaceText("03 decembrie 2026", dateLong);
      body.replaceText("în calitate de delegați", "în calitate de " + kind.role);
      body.replaceText("în calitate de observatori", "în calitate de " + kind.role);
      body.replaceText("{{NUMAR}}", number);
      body.replaceText("{{DATA}}", dateLong);
      body.replaceText("{{TIP_SESIUNE}}", payload.sessionType || "sesiune de lucru ordinară");
      body.replaceText("{{LOCATIE}}", payload.location || "Colegiului Național „Iulia Hasdeu” (Bulevardul Ferdinand I nr. 91)");
      rebuildAnnex_(body, rows);
      doc.saveAndClose();
      var pdfBlob = DriveApp.getFileById(copy.getId()).getAs(MimeType.PDF)
        .setName(copy.getName() + ".pdf");
      var pdf = folder.createFile(pdfBlob);
      results.push({ label: kind.label, docUrl: copy.getUrl(), pdfUrl: pdf.getUrl() });
    });
    if (!results.length) throw new Error("Nu există participanți în niciuna dintre categorii.");
    return htmlResult_(results);
  } catch (err) {
    return HtmlService.createHtmlOutput(
      '<main style="font:16px Arial;max-width:680px;margin:50px auto;padding:24px;color:#70263c">' +
      '<h2>Nu am putut genera adeverințele</h2><p>' + escapeHtml_(err.message || String(err)) + '</p></main>'
    );
  }
}
function validatePayload_(p) {
  if (!p || !p.templateUrl || !p.eventDate || !Array.isArray(p.attendees)) throw new Error("Lipsește linkul modelului, data sau lista participanților.");
  var secret = PropertiesService.getScriptProperties().getProperty("CSE_CERT_SECRET");
  if (!secret || p.secret !== secret) throw new Error("Cheia de acces Google Apps Script este incorectă sau nu a fost configurată.");
  extractId_(p.templateUrl);
  if (!p.attendees.length) throw new Error("Adaugă cel puțin un participant.");
  p.attendees.forEach(function(a) {
    if (!a.name || !a.className || (a.capacity !== "delegate" && a.capacity !== "observer")) throw new Error("Fiecare participant trebuie să aibă nume, clasă și calitate.");
  });
}
function extractId_(url) {
  var match = String(url).match(/docs\.google\.com\/document\/d\/([a-zA-Z0-9_-]+)/);
  if (!match) throw new Error("Linkul trebuie să fie un document Google Docs valid.");
  return match[1];
}
function rebuildAnnex_(body, attendees) {
  var found = body.findText("ANEXĂ:");
  if (!found) throw new Error("În model trebuie să existe un paragraf care conține «ANEXĂ:».");
  var heading = found.getElement().getParent();
  while (heading.getParent().getType() !== DocumentApp.ElementType.BODY_SECTION) heading = heading.getParent();
  var index = body.getChildIndex(heading);
  // Google Docs requires the final paragraph in a body section to remain.
  // Remove old annex content but preserve that mandatory trailing paragraph.
  while (body.getNumChildren() > index + 2) {
    body.removeChild(body.getChild(index + 1));
  }
  var data = [["Prenume Nume", "Clasa"]].concat(attendees.map(function(a) { return [a.name, a.className]; }));
  body.insertTable(index + 1, data);
}
function htmlResult_(results) {
  var cards = results.map(function(r) {
    return '<section style="border:1px solid #e6ddd3;padding:18px;margin:14px 0;border-radius:8px"><h3>' +
      escapeHtml_(r.label) + '</h3><p><a href="' + r.docUrl + '" target="_blank">Deschide documentul Google Docs</a></p>' +
      '<p><a href="' + r.pdfUrl + '" target="_blank">Descarcă PDF-ul</a></p></section>';
  }).join("");
  return HtmlService.createHtmlOutput('<main style="font:16px Arial;max-width:680px;margin:40px auto;padding:24px;color:#30272a">' +
    '<h1 style="color:#70263c">Adeverințele au fost generate</h1>' + cards +
    '<p>Documentele și PDF-urile au fost salvate în același folder Google Drive ca modelul.</p></main>');
}
function escapeHtml_(value) {
  return String(value).replace(/[&<>"']/g, function(c) {
    return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c];
  });
}
