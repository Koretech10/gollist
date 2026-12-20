# Scénarios partagés

Cas JSON exécutés par les tests PHP **et** Dart (`docs/normes/commun.md` §3.2) : un même fichier doit donner le même résultat des deux côtés, à l’exception des notifications d’écrasement, que seul le serveur vérifie (voir `sync/resolution/`). Toute modification d’une règle de synchronisation passe d’abord par ces fichiers, puis par les deux implémentations, dans le même commit.

Un dossier par domaine (`sync/`…), puis un dossier par famille de scénarios, et un fichier par scénario, nommé en anglais et en kebab-case. Les noms des clés JSON sont en anglais, les descriptions en français. Chaque fichier porte une clé `description` : elle sert de nom au test, des deux côtés.

`make check` les joue des deux côtés ; le hook pre-push le lance avant chaque push.

| Dossier | Ce qu’il vérifie | Lu par |
|---|---|---|
| `sync/hlc/` | Échange de HLC entre appareils (`HlcFactory`) : création d’un HLC (`next`) et réception d’un HLC distant (`receive`) | `server/tests/Shared/Scenario/Sync/HlcExchangeScenarioTest.php`, `client/test/shared/scenario/sync/hlc_exchange_scenario_test.dart` |
| `sync/resolution/` | Résolution des modifications concurrentes, champ par champ (`FieldResolver`) : la plus récente gagne ; détection des écrasements et notification de l’auteur perdant (`OverwriteDetector`, serveur seulement) | `server/tests/Shared/Scenario/Sync/FieldResolutionScenarioTest.php`, `client/test/shared/scenario/sync/field_resolution_scenario_test.dart` |

## `sync/hlc/`

Un ou plusieurs appareils, puis une suite d’étapes jouées dans l’ordre. Chaque appareil garde son dernier HLC : une étape réussie le remplace par le HLC obtenu, une étape en erreur le laisse inchangé.

```json
{
    "description": "Un appareil en retard rattrape l’horloge d’un autre appareil",
    "devices": {
        "phone": {
            "deviceId": "01JFZ8Q3V2N6R4T7W9X0Y1Z2A3",
            "lastHlc": null
        }
    },
    "steps": [
        {
            "device": "phone",
            "clockMilliseconds": 1734567890123,
            "action": "next",
            "expectedHlc": "1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3"
        }
    ]
}
```

- `devices` : les appareils, par nom. `deviceId` est l’ULID de l’appareil ; `lastHlc` son dernier HLC au début du scénario, `null` s’il n’en a encore aucun.
- `steps` : les étapes, chacune sur l’appareil `device`, dont l’horloge indique alors `clockMilliseconds` (millisecondes depuis le 1er janvier 1970, en UTC).
- `action` :
  - `next` : l’appareil crée le HLC d’une modification locale ;
  - `receive` : l’appareil reçoit `remoteHlc`, le HLC d’une modification faite sur un autre appareil, et en déduit son nouveau dernier HLC.
- Résultat attendu, l’un ou l’autre :
  - `expectedHlc` : le HLC obtenu ;
  - `expectedError` : l’erreur levée, `hlcOverflow` (le HLC suivant ne tient plus dans le format) ou `invalidHlc` (HLC distant mal formé).

## `sync/resolution/`

L’état initial de quelques champs, puis les opérations, dans l’ordre où elles arrivent, et l’état et les notifications attendus une fois toutes appliquées. Chaque opération est résolue face à la valeur détenue de son champ : si elle gagne, elle en remplace la valeur, le HLC et l’auteur. Si l’une des deux écrase l’autre, l’auteur perdant reçoit une notification. Le client joue les mêmes fichiers mais n’y vérifie que la valeur et le HLC de chaque champ : seul le serveur détecte les écrasements (`CLAUDE.md` §7).

```json
{
    "description": "Deux appareils modifient le même champ : la plus récente gagne, même arrivée en premier",
    "initialState": [
        {
            "entityType": "Item",
            "entityId": "01JFZ9B0000000000000000001",
            "fields": {
                "label": {
                    "value": "2 L lait",
                    "hlc": "1734567800000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3",
                    "author": "alice"
                }
            }
        }
    ],
    "operations": [
        {
            "entityType": "Item",
            "entityId": "01JFZ9B0000000000000000001",
            "field": "label",
            "value": "1 pack lait",
            "hlc": "1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4",
            "previousHlc": "1734567800000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3",
            "author": "bob"
        },
        {
            "entityType": "Item",
            "entityId": "01JFZ9B0000000000000000001",
            "field": "label",
            "value": "1 L lait",
            "hlc": "1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3",
            "previousHlc": "1734567800000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3",
            "author": "alice"
        }
    ],
    "expectedState": [
        {
            "entityType": "Item",
            "entityId": "01JFZ9B0000000000000000001",
            "fields": {
                "label": {
                    "value": "1 pack lait",
                    "hlc": "1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4",
                    "author": "bob"
                }
            }
        }
    ],
    "expectedNotifications": [
        {
            "recipient": "alice",
            "overwrittenHlc": "1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3",
            "winningHlc": "1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4"
        }
    ]
}
```

- `initialState`, `expectedState` : un objet par entité (`entityType`, `entityId`), décrite une seule fois, avec ses champs (`fields`), rangés par nom. Chaque champ donne sa valeur (`value` : texte, booléen, nombre ou `null`), le HLC de cette valeur (`hlc`) et l’utilisateur qui l’a écrite (`author`). L’état attendu décrit les mêmes champs que l’état initial.
- `operations` : les modifications, dans leur ordre d’arrivée : l’entité (`entityType`, `entityId`) et le champ (`field`) modifiés, la nouvelle valeur (`value`), son HLC (`hlc`) et son auteur (`author`). `previousHlc` est le HLC de la valeur qu’elle remplaçait sur l’appareil de son auteur : égal au HLC détenu, l’auteur avait reçu la valeur qu’il modifie ; différent, les deux modifications sont concurrentes. Une opération ne vise qu’un champ de l’état initial. Le serveur ignore une opération déjà reçue, reconnue à son HLC comme il le ferait à son `id` ; pour l’état, le `FieldResolver` la laisse sans effet.
- `expectedNotifications` : les notifications d’écrasement, dans l’ordre où elles sont créées, `[]` s’il n’y en a aucune. Chacune nomme son destinataire (`recipient`), l’auteur de l’écriture écrasée, puis le HLC de l’écriture écrasée (`overwrittenHlc`) et celui de l’écriture gagnante (`winningHlc`). Une écriture n’est écrasée que si les deux modifications sont concurrentes, d’auteurs différents et de valeurs différentes : deux personnes qui cochent le même article ne déclenchent rien.
