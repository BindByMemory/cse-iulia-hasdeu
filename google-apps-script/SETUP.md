# Generatorul de adeverințe colective – Google Apps Script

## Instalare (o singură dată)
1. Deschide https://script.google.com/ și creează un proiect nou.
2. Înlocuiește conținutul fișierului Code.gs cu tot codul din `google-apps-script/Code.gs`.
3. Salvează și alege **Deploy → New deployment → Web app**.
4. Setează **Execute as: Me** și **Who has access: Anyone**, apoi Deploy și autorizează accesul la Google Docs/Drive.
5. În editorul Apps Script, deschide **Project Settings → Script Properties** și adaugă proprietatea `CSE_CERT_SECRET` cu o cheie privată lungă, generată de tine (nu o publica în repo).\n6. Copiază URL-ul Web app (se termină în `/exec`). În CȘE Hub, introdu URL-ul, cheia privată și linkul modelului în pagina Adeverințe.

## Modelul Google Docs
- Introdu linkul documentului-model în CȘE Hub la „Link model Google Docs”.
- Modelul trebuie să conțină textul „ANEXĂ:” într-un paragraf separat.
- Scriptul înlocuiește numărul din formatul „Nr. xxx/dd.mm.yyyy”, data „03 decembrie 2026” și formularea „în calitate de delegați” / „în calitate de observatori”.
- Opțional, poți folosi placeholder-ele `{{NUMAR}}`, `{{DATA}}`, `{{TIP_SESIUNE}}`, `{{LOCATIE}}`.
- După „ANEXĂ:”, scriptul elimină conținutul existent și inserează tabelul actualizat cu coloanele „Prenume Nume” și „Clasa”.

La generare se creează doar documentele colective pentru categoriile care au participanți: Delegați și Observatori. Pentru fiecare se creează o copie Google Docs și un PDF în același folder Drive ca modelul. Numele și clasele sunt trimise din lista introdusă de BEx în CȘE Hub.
