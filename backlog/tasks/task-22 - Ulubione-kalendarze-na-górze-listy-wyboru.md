---
id: TASK-22
title: Ulubione kalendarze na górze listy wyboru
status: Done
assignee: []
created_date: '2026-12-08 16:37'
updated_date: '2026-12-08 16:44'
labels: []
dependencies: []
ordinal: 22000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Przypinanie kalendarzy; przypięte stoją na górze listy wyboru (web i Flutter). Gotowe, gdy przypięcie przetrwa ponowne otwarcie i da się je cofnąć. Wybrane przez usera przy TASK-20.
<!-- SECTION:DESCRIPTION:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Ustawienia > Ulubione kalendarze: pola wyboru; grupa „Ulubione” na górze listy (web: tylko pełna lista, nie przy filtrowaniu; Flutter: bez dubli w „Ostatnio”). Klucz kalkal-fav-cals. Commit 4abd814 (niewypchnięty). Sprawdzone: web headless (desktop, telefon, e-ink); Flutter na MacBooku 44/44, bez oględzin na urządzeniu.
<!-- SECTION:NOTES:END -->
