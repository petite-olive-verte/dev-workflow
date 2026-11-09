---
name: blast-radius
description: Chercher ce que le diff d'une issue peut casser hors du diff, et prouver par du code le fait qui le rend sûr, avec le blast-radius de pstack (Lauren Tan), sans arena. À lancer avant code-review quand issue-scope.sh --shared sort en 1 (contrat d'API, migrations, droits ou code partagé touchés).
---

# Blast radius (enveloppe)

Le `blast-radius` de pstack n'est lançable qu'à la main (`disable-model-invocation`). Cette enveloppe le
fait tourner pendant `implement`, y compris dans un sous-agent qui travaille sans le développeur. Elle
lit le fichier amont à chaque appel, jamais une copie : une mise à jour de pstack s'applique d'elle-même.

## Quand

Avant `code-review`, sur une issue dont le diff touche du partagé :
`"${CLAUDE_PLUGIN_ROOT}/scripts/issue-scope.sh" --shared` sort en 1. S'il sort en 0, on n'appelle pas
l'enveloppe et on écrit `skip: blast-radius — diff hors partagé`.

## Étapes

1. Trouver le skill amont : `"${CLAUDE_PLUGIN_ROOT}/scripts/upstream-skill.sh" pstack@cursor-plugins blast-radius`.
   S'il sort en 1, s'arrêter et le dire au développeur : « blast-radius de pstack introuvable ». Ne jamais
   le remplacer par une méthode à soi.
2. Lire ce fichier en entier, et suivre ses étapes 1 à 5 et sa section « What to hand back » sur le diff
   de l'issue.
3. **Sans arena** : sauter son étape 6, et toute délégation à plusieurs modèles. Un diff trop large pour
   un seul agent le dit dans le compte rendu ; le développeur décide de lancer `/pstack:blast-radius` lui-même.
4. Écrire seulement des scripts de vérification jetables, hors du dépôt (le dossier temporaire de la
   session), et les supprimer après. Ne rien corriger, ne rien commiter.

## Rendu

Le compte rendu de pstack (ce que fait le changement, le fait de sûreté prouvé ou « non prouvé », les
risques avec leur `file:line`, ce qui est écarté, le test à lancer avant merge), en français. Il fait
partie de ce qui est présenté au développeur avec le diff (I4), à côté de la `code-review`.
