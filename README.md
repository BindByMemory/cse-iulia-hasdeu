# CȘE · Iulia Hașdeu — prototip vizual

Aplicație React + TypeScript, mobile-first, cu date fictive și interacțiuni locale.

## Rulare locală
1. Instalează Node.js LTS (https://nodejs.org).
2. Deschide terminalul în folderul proiectului.
3. Rulează `npm install`.
4. Rulează `npm run dev`.
5. Deschide adresa locală afișată de Vite.

Pentru verificarea compilării: `npm run build`.

## Ce include prototipul
- Ecrane Acasă, Ședințe, Anunțuri (pagini individuale), Membri, Profil.
- Secțiuni Adeverințe, Feedback, Formular de alertă și Identificare QR.
- Moduri demonstrative BEx / Delegat.
- Temă luminoasă/întunecată.
- Manifest PWA și service worker minimal.
- Date exclusiv fictive.

## Limitări importante
Acesta NU este un sistem de producție. Nu are autentificare, backend, sincronizare, încărcare reală de PDF-uri, notificări sau verificare QR criptografică. Butoanele de confirmare, desemnare, feedback și alertă sunt demonstrații locale. Nu introduce date personale, parole, informații despre incidente reale sau documente oficiale.

## Principii GDPR pentru etapa următoare
Înainte de lansare:
- Stabiliți operatorul de date (probabil unitatea de învățământ, nu presupuneți că aplicația sau BEx este operatorul).
- Documentați scopurile și temeiurile juridice pentru fiecare prelucrare; nu folosiți consimțământul ca soluție universală.
- Verificați implicarea responsabilului cu protecția datelor (DPO) al școlii și procedurile interne.
- Minimizați datele colectate; nu colectați CNP, adresă, data nașterii sau număr de telefon dacă nu sunt necesare.
- Separați datele obișnuite de alertele care pot conține date sensibile. Nu promiteți anonimat fără proiectare și evaluare.
- Stabiliți acces pe roluri, RLS, jurnalizare proporțională, retenție și ștergere.
- Folosiți HTTPS, autentificare sigură, MFA pentru administratori, protecție anti-abuz și backup.
- Nu păstrați tokenuri, profile private, rapoarte sau documente private în cache-ul PWA.
- Stabiliți informarea persoanelor vizate, procedura de exercitare a drepturilor și un canal de incidente.
- Faceți o evaluare de impact (DPIA) dacă prelucrarea este susceptibilă să genereze risc ridicat; validați cu DPO/jurist înainte de utilizare.

## Arhitectura backend propusă ulterior
Supabase Auth + PostgreSQL + RLS + Storage privat + Edge Functions.
- `profiles`: ID auth, nume afișat, clasă, rol, stare cont.
- `meetings`, `meeting_agenda`, `meeting_delegations`: ședințe și desemnarea delegatului existent.
- `announcements`, `announcement_attachments`: anunțuri detaliate și atașamente.
- `feedback`: feedback separat de alerte.
- `alerts`: acces restricționat sever, status și responsabil alocat.
- `certificates`: metadate documente; PDF în bucket privat, livrat prin URL semnat cu expirare.
- `qr_challenges`: nu stocați cheia HMAC în client; generare/verificare exclusiv în Edge Function. Recomandare: semnătură de cel puțin 128 biți, expirare scurtă, limitare rată și protecție replay.

Acest README este ghid tehnic inițial, nu consultanță juridică și nu certifică conformitatea GDPR.
