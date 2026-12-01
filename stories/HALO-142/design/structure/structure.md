# HALO-142 — מבנה: בחירת המסע במסך New Epic

עוקב אחר R17 · אפיק HALO-141.

## What changes

- מה אפשר אחרי הסיפור: לבחור, כשפותחים אפיק, אם הסוכן מנסח "PRD" בלבד או "PRD and stories".
- מסכים חדשים: none.
- מסכים שמשתנים: New Epic — נוספת בקרת בחירה "PRD" | "PRD and stories", ו-"PRD" נבחר מראש.
- מסכים שמראים את השינוי ברכיבים שיש להם היום: חלונית האפיק (שיחה, כרטיס ההתקדמות, מסמכי האפיק, שער הסיום). מסכים שהוסרו: none. כל שאר המסכים נשארים כמו היום, ובתרשים הם מצוירים מעוגלים.

Devices: desktop, landscape, 1280×720 (Playwright `Desktop Chrome` ב-`harel-pdlc-frontend-539650d6a7/playwright.config.ts`; ל-NewEpicPage אין פריסה לטלפון)

## Personas

| פרסונה | צרכים וכאבים |
|---|---|
| מנהל מוצר שפותח אפיק ב-Halo | צריך לבחור את המסע לכל אפיק בנפרד. היום אין בחירה: כל אפיק עובר במסע אחד. |

## User interaction

```mermaid
flowchart LR
  WS(["Workspace — sidebar"]) -->|"New Epic"| NE["New Epic"]
  NE -->|"Cancel"| WS
  NE -->|"Create epic, PRD (ברירת מחדל)"| EP(["Epic pane"])
  NE -->|"Create epic, PRD and stories"| EP
```

## Screen inventory

| screen | purpose | main elements | states | based on |
|---|---|---|---|---|
| New Epic | בחירת המסע כשפותחים אפיק | בקרת בחירה חדשה "PRD" \| "PRD and stories" בשורת האפשרויות, ליד ה-pills של Jira ו-Confluence; תיאור קצר מתחתיה שמשתנה לפי הבחירה | default ("PRD" נבחר מראש) · "PRD and stories" נבחר · loading (הבקרה נעולה בזמן "Creating…") · error (היצירה נכשלה, הבחירה נשמרת) | `harel-pdlc-frontend-539650d6a7/src/halo/workspace/NewEpicPage.tsx` |

## Open branches

1. **Q7: איזו אפשרות נבחרת מראש?** הנחתי "PRD", המסע הישן, לפי הנחת העבודה בסיפור ולפי קריטריון 1. אם Q7 תוכרע אחרת, משתנה רק הבחירה ההתחלתית.
2. **איזו צורה לבקרה ואיפה למקם אותה?** הנחתי בקרה מפולחת (segmented) בשורת ה-pills, `halo-new-epic__options`. שתי אפשרויות שאחת מהן חייבת להיות נבחרת מתאימות לבקרה מפולחת, והיא נכנסת לשורה שכבר יש בה את הגדרות האפיק.
3. **האם הבחירה נשמרת בין אפיקים?** הנחתי שלא: כל פתיחה של New Epic מתחילה ב-"PRD". זו האפשרות השמרנית, והיא תואמת לסיפור, שמדבר על בחירה מפורשת לכל אפיק.
4. **האם אפשר להחליף מסע אחרי שהאפיק נוצר?** הנחתי שלא. הסיפור מגביל את השינוי ל-New Epic, וכל מסך אחר נשאר כמו היום.

## Assumptions

כל ארבע ההכרעות ב-Open branches התקבלו במצב auto, בלי לשאול: ברירת המחדל "PRD"; בקרה מפולחת בשורת ה-pills; אין זיכרון של הבחירה בין אפיקים; אין החלפת מסע אחרי היצירה.
