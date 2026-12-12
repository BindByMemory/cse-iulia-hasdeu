# CȘE – Colegiul Național „Iulia Hașdeu”

Aplicație React + Vite conectată la Supabase.

## Pornire locală
npm install
npm run dev

## Configurare
Proiectul folosește URL-ul Supabase și cheia publishable publică în src/lib/supabase.ts. Pentru alte medii, setează VITE_SUPABASE_URL și VITE_SUPABASE_PUBLISHABLE_KEY. Cheia publishable este destinată clientului; nu folosi niciodată o cheie secretă/service-role în browser.

## Primul cont BEx (necesită un singur pas în Dashboard)
Nu există înregistrare publică și nu există încă utilizatori în proiect. În Supabase Dashboard:
1. Authentication → Users → Add user.
2. Creează utilizatorul cu e-mail și parolă și bifează confirmarea e-mailului.
3. Copiază UUID-ul utilizatorului.
4. În SQL Editor rulează, înlocuind UUID-ul și numele:
   insert into public.profiles (id, full_name, class_id, role, active)
   values ('UUID-UL-UTILIZATORULUI', 'Numele administratorului', null, 'bex', true);
5. Autentifică-te în aplicație. BEx poate adăuga clase și crea conturi de reprezentanți/delegați.

## Funcționalități conectate în această etapă
- autentificare e-mail/parolă și resetare parolă;
- profil și rol încărcate din baza de date, nu selectate de utilizator;
- listă de clase și membri;
- BEx poate publica ședințe și anunțuri, fixa anunțuri, adăuga clase și crea conturi;
- reprezentanții pot desemna un delegat existent din propria clasă pentru o ședință;
- confirmarea participării este separată de desemnare;
- feedback și formular de alertă;
- RLS și limite de un reprezentant / maximum trei delegați activi per clasă.

## Lucruri rămase înainte de utilizare completă
- deploy și testare Edge Function create-member;
- emitere/verificare QR semnat pe server;
- bucket privat și interfață pentru PDF-uri;
- interfață BEx pentru gestionarea feedbackului/alertelor și audit;
- configurare SMTP pentru e-mailuri și resetare;
- validarea operatorului de date, informării GDPR, responsabilului și termenelor de retenție de către școală.

Nu introduce date personale reale până când aceste verificări și proceduri nu sunt finalizate.
