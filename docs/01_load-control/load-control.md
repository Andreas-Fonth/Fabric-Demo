# Load Control (Ladesteuerung)

**Zweck:** Zentrale, metadatengesteuerte Steuerung und Protokollierung der Ladeprozesse in **Microsoft Fabric** über `[meta].[PipelineControl]` sowie die Prozeduren im Schema `[meta]`.  
**Abgrenzung zu `csv2stg`:** Die konkrete Lade- und Logging-Strecke von CSV über das Lakehouse nach `stg` sowie die Lauf-/Tabellenprotokolle (`ExecutionRun`, `TableLoadLog`) sind in der Pipeline-Dokumentation (`../pipelines/csv2stg.md`) beschrieben.

**Kontext & Artefakte:**
* **Workspace ID:** `d48fd0db-fadc-4e6a-bdd3-bd924b597681`
* **Lakehouse ID:** `58aebfb8-fbba-4664-b42d-e39de7fe64d4`
* **Warehouse ID:** `ce0a493b-7f62-4c13-bd57-4ea3d7643d6e`
* **Semantic Model:** `EDWH_GOLD` (Direct Lake, über `gold`)

---

## 1. Steuerungsmodell: `[meta].[PipelineControl]`

Die Tabelle `[meta].[PipelineControl]` definiert, **welche** Tabellen aus **welcher** Quelle in **welches** Ziel und nach **welcher** Ladeart verarbeitet werden.

| Spalte | Typ (Richtwert) | Beschreibung |
| :--- | :--- | :--- |
| `ID` | `INT` | Eindeutiger Primärschlüssel des Steuereintrags (`INT` ist für Steuertabellen ausreichend). |
| `SourceSchema` | `NVARCHAR` / `VARCHAR` | Schema der Quelltabelle. |
| `SourceTable` | `NVARCHAR` / `VARCHAR` | Name der Quelltabelle. |
| `TargetSchema` | `NVARCHAR` / `VARCHAR` | Schema der Zieltabelle (z. B. `stg`). |
| `TargetTable` | `NVARCHAR` / `VARCHAR` | Name der Zieltabelle. |
| `LoadType` | `VARCHAR` | Ladeart (z. B. `Full` oder `Incremental`). |
| `UpdateIngestionColumn` | `NVARCHAR` / `VARCHAR` / `BIT` | Steuerung bzw. Spaltenbezug für den Ingestion-Zeitstempel / inkrementelle Verarbeitung. |
| `IsActive` | `BIT` | Aktiv-Schalter (`1` = wird im Lauf berücksichtigt, `0` = deaktiviert/pausiert). |

---

## 2. Prozeduren im Schema `[meta]` (Fabric Data Warehouse)

Im Schema `[meta]` stehen drei Prozeduren zur Verfügung:

1. **`[meta].[sp_GetLoadControl]`:** Liefert die aktiven Steuereinträge aus `[meta].[PipelineControl]` (`WHERE [IsActive] = 1`) für die `Lookup`-Aktivität.
2. **`[meta].[sp_LogEvent]`:** Zentraler Event-Einstieg für Pipeline-Läufe (z. B. `RUN_START`, `RUN_END` und ggf. `TABLE_LOAD` auf `[meta].[ExecutionRun]` / `[meta].[TableLoadLog]`).
3. **`[meta].[sp_LogTableLoad]`:** Protokolliert den einzelnen Tabellenlauf inklusive Zeitstempel-Fallback (`[util].[sp_GetIngestionTime]`), `IngestionDateTime`-Aktualisierung bei Erfolg, automatischer Zeilenzählung (`COUNT_BIG(1)`) und `DurationSeconds` in `[meta].[TableLoadLog]`.

---

## 3. Zusammenspiel mit Fabric Data Pipelines (`Lookup` & `ForEach`)

1. **Run starten:** `[meta].[sp_LogEvent]` mit `@EventType = 'RUN_START'` und `@ExecutionID = @pipeline().RunId` aufrufen.
2. **Steuerdaten laden (`Lookup`):**
   * Aufruf von `[meta].[sp_GetLoadControl]` auf das Warehouse.
   * **`First row only` deaktivieren (`false`)**, damit `.output.value` ein Array für `ForEach` liefert.
3. **Schleife ausführen (`ForEach`):**
   * `Items`: `@activity('<LookupName>').output.value`
   * Zugriff auf Felder im Schleifenkörper über `@item().SourceSchema`, `@item().SourceTable`, `@item().TargetSchema`, `@item().TargetTable`, `@item().LoadType` und `@item().UpdateIngestionColumn`.
   * Parallelität (`Sequential = false` Standard) über `Batch count` steuern; `Sequential = true` nur bei zwingender Reihenfolge oder Sperren.
   * Keine verschachtelten `ForEach`-, `If Condition`- oder `Switch`-Aktivitäten direkt in `ForEach` verwenden; bei Bedarf eine Sub-Pipeline (`Invoke Pipeline`) aufrufen.
   * Kein `Set Variable` auf dieselbe Pipeline-Variable innerhalb paralleler Iterationen (Race-Condition-Risiko).
4. **Tabellenlauf protokollieren & Pipeline abschließen:**
   * Tabellenläufe über `[meta].[sp_LogTableLoad]` (bzw. `@EventType = 'TABLE_LOAD'` über `[meta].[sp_LogEvent]`, falls dort gebündelt) protokollieren.
   * Nach `ForEach` über `On Success` bzw. `On Failure` `[meta].[sp_LogEvent]` (`@EventType = 'RUN_END'`) ausführen, um Status, Endzeit und ggf. Fehlermeldung festzuhalten.

---

## 4. Prüfabfragen für die Administration

```sql
-- Aktive und deaktivierte Steuereinträge prüfen
SELECT
    [ID],
    [SourceSchema],
    [SourceTable],
    [TargetSchema],
    [TargetTable],
    [LoadType],
    [UpdateIngestionColumn],
    [IsActive]
FROM [meta].[PipelineControl]
ORDER BY [ID];
