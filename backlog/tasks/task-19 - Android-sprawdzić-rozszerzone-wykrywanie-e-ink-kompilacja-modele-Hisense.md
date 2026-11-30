---
id: TASK-19
title: 'Android: sprawdzić rozszerzone wykrywanie e-ink (kompilacja, modele Hisense)'
status: To Do
assignee: []
created_date: '2026-11-29 18:03'
labels:
  - ux
  - android
dependencies: []
ordinal: 19000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Commit 1db6ab6 rozszerzył listę urządzeń e-ink w MainActivity.kt (EinkDevices: lista z KOReader DeviceInfo.kt, WordPress-Android PR 22663, Readest PR 6392). Kod Kotlin NIE był kompilowany: heavy-guard blokuje gradlew także przez ssh na MacBooka bez zgody usera.

Do zrobienia:
- skompilować na MacBooku (ssh macbook-umk, ~/build/kalkal/flutter_app/android: ./gradlew :app:compileDebugKotlin) za zgodą usera;
- potwierdzić Build.MODEL / Build.DEVICE Hisense A9 (HLTE556N?), A5 (HLTE202N?), A7 (brak danych — nie dodano) — źródła podawały kod urządzenia, nie wprost MODEL;
- rozważyć test jednostkowy EinkDevices.matches (czysta funkcja);
- web (js/display.js) ma własne wykrywanie — sprawdzić, czy też potrzebuje ręcznego wyboru „E-ink?” na dole ustawień (Flutter ma od commita a578d07).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Kotlin kompiluje się (compileDebugKotlin bez błędów)
- [ ] #2 Modele Hisense potwierdzone źródłem albo urządzeniem; A7 dodany lub świadomie pominięty
- [ ] #3 Decyzja co do parytetu webu zapisana w tikecie
<!-- AC:END -->
