---
id: TASK-23
title: Format kopiowanej daty do wyboru
status: Done
assignee: []
created_date: '2026-12-08 16:37'
updated_date: '2026-12-08 16:44'
labels: []
dependencies: []
ordinal: 23000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Ustawienie formatu skopiowanej daty, np. podwójna (źródłowa / docelowa). Gotowe, gdy wybór jest zapamiętany i działa w przycisku kopiowania (web i Flutter). Wybrane przez usera przy TASK-20.
<!-- SECTION:DESCRIPTION:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Ustawienia > Kopiowana data: Sama data (domyślnie) / Data z erą / Podwójna data (źródłowa / docelowa). Wybrany format jest pierwszym przyciskiem kopiowania; pozostałe zostają. Klucz kalkal-copy-mode (default|era|dual). Commit 4abd814 (niewypchnięty). Sprawdzone: web headless (desktop, telefon, e-ink); Flutter na MacBooku 44/44, bez oględzin na urządzeniu.
<!-- SECTION:NOTES:END -->
