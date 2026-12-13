# CȘE – Colegiul Național „Iulia Hașdeu”

Aplicație React + Vite conectată la Supabase.

## Pornire locală
npm install
npm run dev

## Configurare
Proiectul folosește URL-ul Supabase și cheia publishable publică în src/lib/supabase.ts. Pentru alte medii, setează VITE_SUPABASE_URL și VITE_SUPABASE_PUBLISHABLE_KEY. Cheia publishable este destinată clientului; nu folosi niciodată o cheie secretă/service-role în browser.

## Primul cont BEx (un pas manual în Dashboard)
Interfața nu oferă înregistrare publică. Pentru blocarea completă a înscrierilor directe prin API, dezactivează și opțiunea de sign-ups în setările Authentication ale proiectului. În Supabase Dashboard:
1. Authentication → Users → Add user.
2. Creează utilizatorul cu e-mail și parolă și bifează confirmarea e-mailului.
3. Copiază UUID-ul utilizatorului.
4. În SQL Editor rulează, înlocuind UUID-ul și numele:
   insert into public.profiles (id, full_name, class_id, role, active)
   values ('UUID-UL-UTILIZATORULUI', 'Numele administratorului', null, 'bex', true);
5. Autentifică-te în aplicație. BEx poate adăuga clase și crea conturi pentru reprezentanți, delegați și directori de departament.

## Roluri și permisiuni
- **Biroul executiv (BEx):** administrare, creare conturi, gestionare membri și clase, programarea ședințelor, publicarea și fixarea anunțurilor, certificate și gestionarea formularelor.
- **Reprezentant:** acces la informațiile consiliului, confirmarea participării și desemnarea unui delegat existent din propria clasă pentru o ședință.
- **Delegat:** acces la informațiile consiliului și confirmarea participării.
- **Director de departament:** poate publica anunțuri CȘE și vedea informațiile consiliului; nu poate programa ședințe, crea conturi, administra membri/clase, fixa, modifica sau șterge anunțuri. Profilul păstrează denumirea departamentului.

## Funcționalități conectate
- autentificare e-mail/parolă și resetare parolă;
- listă de clase și membri;
- ședințe, desemnări și confirmări de participare;
- anunțuri cu fixare rezervată BEx;
- feedback și raportare de alertă, cu inbox de gestionare pentru BEx;
- QR dinamic cu semnături HMAC-SHA256, rotație la fiecare 500 ms și verificarea a șase coduri consecutive;
- scanare QR cu camera telefonului;
- bucket privat pentru adeverințe PDF, cu linkuri semnate temporare;
- RLS și limite de un reprezentant / maximum trei delegați activi per clasă.

## Pași de lansare încă necesari
- funcția Edge `create-member` este în repository la `supabase/functions/create-member/index.ts`, dar nu a putut fi publicată automat din conexiunea curentă; trebuie deployată în Supabase pentru ca BEx să poată crea conturi din aplicație;
- verificarea autentificării, QR-ului și PDF-urilor cu primul cont BEx real;
- configurarea SMTP pentru e-mailuri și resetarea parolei;
- pentru adeverințele observatorilor este necesar un flux separat;
- validarea operatorului de date, informării GDPR, responsabilului și termenelor de retenție de către școală.

Nu introduce date personale reale până când aceste verificări și proceduri nu sunt finalizate.
