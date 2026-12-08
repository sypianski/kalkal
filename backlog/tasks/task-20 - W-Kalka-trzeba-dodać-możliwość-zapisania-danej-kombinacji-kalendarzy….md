---
id: TASK-20
title: >-
  Zapis domyślnej pary kalendarzy (Z → Na) w kalkal + propozycje dalszych
  ustawień
status: Done
assignee: []
created_date: '2026-12-08 16:21'
updated_date: '2026-12-08 16:28'
labels:
  - tiketilo
dependencies: []
ordinal: 20000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
_Interpretacja agenta z kontekstem projektu; w razie rozbieżności wiążą słowa usera poniżej._

1. W konwerterze (strona i aplikacja Flutter) dać możliwość zapisania wybranej pary kalendarzy „Z → Na” jako domyślnej. Zapis jest lokalny (localStorage w przeglądarce, shared_preferences w aplikacji), bo kalkal nie ma kont użytkowników.
   Gotowe, gdy: po ponownym otwarciu konwerter startuje z zapisaną parą, a zapis da się cofnąć.
2. Zastanowić się, jakie jeszcze ustawienia przydałyby się użytkownikom („ustawy” w nagraniu odczytane jako „ustawień”). Gotowe, gdy: user dostał listę propozycji do wyboru.

**Słowa usera**

> W Kalka trzeba dodać możliwość zapisania danej kombinacji kalendarzy jako domyślny dla danego użytkownika w aplikacji albo w ciasteczkach. i trzeba się zastanowić, czy nie ma więcej ustawy, które mogłyby się przydać użytkownikom.

**Tiketilo**

- co dalej: agent od razu w tle, bez zmiany fokusu
- poziom agenta: sonnet
- konto: prywatne
- stan: tiketilo uruchamia agenta w karcie herdr (w tle)
- wpis tiketilo: 7c9f24d0a33f
<!-- SECTION:DESCRIPTION:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Zrobione: przycisk „Zapisz jako domyślne” pod polem „Na” (web + Flutter), klucz kalkal-default-pair; w Ustawieniach podgląd i usuwanie (Flutter: sekcja tylko gdy para zapisana). Link z parametrami (?cal=&y=) i historia nie zmieniają zapisu. Cache SW v80, dodane settings.html do CORE_ASSETS.
Sprawdzone: web w headless Chromium (desktop, telefon, e-ink); Flutter na MacBooku: 10 testów padało już przed zmianą (ekran Autor, Row z crossAxisAlignment.stretch bez IntrinsicHeight, pages_screens.dart); z tą poprawką tylko na kopii na MacBooku przeszło 41/41. Poprawka NIE jest w repo.
Niewypchnięte (repo publiczne, push = deploy). Wersja aplikacji niepodbita (brak wydania).
Zauważone: bez zapisanej pary, gdy ostatnie „Z” to AD, konwerter startuje z AD → AD (stan sprzed zmiany).
Propozycje ustawień: (a) wybór i kolejność kalendarzy w „Inne współczesne kalendarze”, (b) pisownia nazw miesięcy hidżry: naukowa ISO 233 / potoczna, (c) ulubione kalendarze na górze listy wyboru, (d) format kopiowanej daty.
<!-- SECTION:NOTES:END -->
