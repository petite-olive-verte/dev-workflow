---
name: "setup-dev-workflow"
description: "Installe dans un repo le workflow de dev d'Olivier (skills Matt Pocock, grill par epic, implement par issue, validations humaines, tests 3 niveaux, PR documentée). À lancer une fois par repo."
---

# Installer le workflow de développement

Tu configures le repo courant pour qu'il suive le workflow ci-dessous. Ce skill est générique : tout ce qui dépend du projet (stack, commandes, tracker, conventions), tu le **découvres dans le repo**, tu ne le supposes pas.

## Le workflow à installer

Cette section est la **seule source** des règles. L'étape 3 en tire le `CLAUDE.md` du repo.

**Une fois par repo** : `setup-matt-pocock-skills` (tracker, labels de triage, docs du domaine).

### Par epic (lot de 3 à 6 issues formant une feature)

- **E1. Grill.** `grill-with-docs` sur tout le lot, juste avant de l'attaquer, jamais tout le backlog d'un coup. Il met à jour `CONTEXT.md` et les ADR, et complète chaque issue : décisions, critères d'acceptation, **plan de tests**, liste des **fixtures** (E4). **Maquettes** : pour toute issue qui touche un écran ou un parcours, ouvre la maquette Claude Design correspondante ; si elle manque, est ancienne ou ambiguë, **demande-la à Olivier dans le doute** (jamais de deviner l'UI) et note les écarts assumés dans l'issue. Les questions sans réponse immédiate se posent à Olivier une décision à la fois, avec un cas concret, des options A/B puis ta recommandation. 🧍 **Validation n°1** : les décisions.
- **E2. Découpage.** `to-tickets` seulement si des issues sont horizontales ou mal découpées (tranches verticales, dépendances). 🧍 Validation de l'ordre.
- **E3. Feature branch.** `epic/<slug>` (le slug du label `epic:*`), créée depuis la branche par défaut avant la première issue. Les issues y sont mergées une par une ; l'epic finie, PR `epic/<slug>` → branche par défaut. 🧍 Validation de l'epic entière.
- **E4. Fixtures.** Chaque epic livre les données qui permettent de **tester sa fonctionnalité sur dev** sans les refaire à la main, plus tard et par quelqu'un d'autre. Elles étendent les commandes de scène du repo (découvre-les : une scène de développement et une scène de recette, jouées par une commande ou une cible `make`), jamais un second mécanisme. Décidées au grill, livrées dans une issue du lot (ou une part d'issue) :
  - **rejouables** : sans doublon ni erreur à la relance, sans effacer ce qu'un testeur a saisi ;
  - **sans secret en dur** : mot de passe ou jeton lus dans la configuration de l'environnement, jamais dans le code ni en argument ;
  - **complètes pour la recette** : cas nominal, cas vide, de quoi jouer un refus (un compte sans le droit) ; chaque rôle touché a un compte qui voit quelque chose ;
  - **datées avec le jour** quand la fonctionnalité dépend de la date (tâches du jour, créneaux) ;
  - **nommées dans la procédure de test** : la commande à lancer sur dev, et l'environnement, figurent dans le récap de fin d'epic et dans le commentaire « Recette ».

  Une epic dont la procédure de test demande de créer des données à la main n'est pas prête pour la recette.
- **E5. Parallélisation.** Un agent qui travaille sur une epic, dans un worktree, ne déroule pas les issues une à une quand il peut en mener plusieurs de front : c'est du temps gagné. Il retient celles dont les dépendances sont levées (une dépendance compte comme levée quand sa PR est mergée dans la feature branch) et qui ne touchent pas les mêmes fichiers ; au moindre doute sur un recouvrement, il les passe en série. Un sous-agent par issue, chacun dans son propre worktree et sa propre pile (un worktree libre avant d'en créer un, jamais la pile d'un worktree pris), sur sa branche `<type>/<N>-<slug>` depuis la feature branch. Les sous-agents partagent la base de test, l'API e2e et le limiteur de connexion : un seul run e2e à la fois sur une pile. Le reste ne change pas : une issue = une session `implement`, le TDD, la `code-review`, et les validations du développeur (chaque diff reste relu, l'un après l'autre ; personne ne commite avant l'accord).
- **E6. Pas de CI sur une PR d'issue vers l'epic.** Pour merger une PR d'issue dans la feature branch, on ne lance pas la CI et on n'attend pas son vert : le run complet local d'avant la review fait foi. La CI se joue une fois, sur la PR d'epic vers la branche par défaut. Pour que ce soit vrai, la branche de l'epic sort du déclencheur `pull_request` de la CI ; avant de le retirer, vérifie que le ruleset n'exige aucun check sur les branches d'epic. Contrepartie à dire au développeur : ce que la CI jouait par PR d'issue (la mutation de l'API, par exemple) ne se joue plus qu'à la PR d'epic.
- **E7. Tri simple / complexe.** Au grill du lot, chaque issue reçoit un niveau. Elle est **simple** si les six critères sont vrais : (1) une seule app ; (2) pas de changement du contrat d'API ; (3) pas de migration de base ; (4) ni les droits ni le code partagé ; (5) aucun écran ni parcours nouveau, ou une maquette existante suivie sans écart ; (6) un comportement attendu qui tient en une phrase vérifiable. Un critère faux ou **incertain** la rend **complexe**. Les chemins des critères 1 à 4 sont dans `.claude/dev-workflow.json` (`apps`, `triage.paths`) ; `${CLAUDE_PLUGIN_ROOT}/scripts/issue-scope.sh` les vérifie sur un diff, et sert aussi pendant l'implémentation (I2). L'agent **propose** le niveau et poste dans l'issue un commentaire qui coche les six critères, avec pour chacun le fait qui le décide ; 🧍 le développeur valide ou inverse d'un mot, puis le label est posé (`triage.labels` de la config, `simple` et `complexe` par défaut). Une issue hors epic reçoit son niveau au triage (skill `triage`), en même temps que son label d'app.

### Par issue, dans une session neuve

- **I1. Branche.** `<type>/<N>-<slug>` **depuis la feature branch de l'epic**, jamais depuis la branche par défaut ; la PR la vise. Une issue sans epic part de la branche par défaut (`develop` quand le repo a `develop` et `main`) et sa PR la vise. La carte passe en « In progress » **avant d'écrire une ligne** (voir Board).
- **I2. Implémentation.** `implement #N` : TDD (avec le filtre de tests, voir Tests), puis, **hors epic seulement**, **mutation de chaque app touchée** (voir Tests), puis `code-review` sur deux axes (Standards / Spec). `prototype` ou `diagnosing-bugs` si besoin. Spec floue ou ambiguë : on s'arrête et on demande, jamais deviner.
  - **Issue simple** (E7) : elle saute la préparation, jamais le filet. Pas de grill de l'issue, pas de spec écrite, pas de lecture de maquette ; son plan de tests tient en trois lignes dans l'issue. Elle garde le TDD, la `code-review`, la mutation (celle de l'epic, ou la sienne hors epic) et la validation n°2. Chaque étape sautée reste écrite, dans la todo et dans le résumé présenté au développeur, sous la forme `skip: <étape> — <raison>`.
  - **Bascule** : avant la `code-review` d'une issue simple, `issue-scope.sh` sur le diff. Si un critère tombe, ici ou plus tôt (un champ absent du contrat découvert en plein TDD, par exemple), l'agent **s'arrête** : il passe le label en `complexe`, écrit dans l'issue le critère tombé et pourquoi, et attend le développeur. Le code reste dans le worktree, sans commit ; les étapes manquantes (grill de l'issue, plan de tests à trois niveaux, maquette) se font avec lui avant de reprendre.
  - **Issue complexe** : le cycle complet, sans ajout.
  - **Blast radius, pour toute issue** : avant la `code-review`, `${CLAUDE_PLUGIN_ROOT}/scripts/issue-scope.sh --shared`. S'il sort en 1 (contrat d'API, migrations, droits ou code partagé touchés), `/dev-workflow:blast-radius` sur le diff : le blast-radius de pstack, sans arena, dont le compte rendu rejoint le diff présenté au développeur (I4). S'il sort en 0 : `skip: blast-radius — diff hors partagé`.
  - **Vérification formelle, pour toute issue**, dans un repo qui a des skills `verify-*` (`.claude/skills/verify-*/`) : si le diff touche le code qu'un de ces skills dit couvrir, l'agent suit ce skill avant la `code-review`. Un changement voulu de ce code se décrit d'abord dans le modèle, vérifié avant d'écrire le code. Un contre-exemple est un bug à rapporter ou une erreur du modèle à corriger, jamais une raison d'affaiblir une propriété ou une borne. Le résultat rejoint le diff présenté au développeur (I4) et la section « Tests » de la PR. Si le skill signale du code couvert modifié hors du diff en cours (des changements passés n'ont pas relancé la vérification), l'agent s'arrête et donne au développeur la ligne à taper : `/pstack:maintain-formal-verification-skill`. Diff hors du code couvert : `skip: vérification formelle — diff hors code couvert`.
- **I3. Postman**, pour toute issue API/backend qui ajoute ou change des routes : une collection Postman par issue **dans le code du dépôt** (`api/postman/<ID>-<slug>.postman_collection.json`, importable telle quelle dans Postman, jouée par `make walk ID=<ID>`), jamais dans l'application Postman ni par le MCP Postman (clé d'API expirante, non versionnée), avec le parcours complet : connexion par rôle, appels dans l'ordre, un cas de refus. Olivier teste et visualise les routes lui-même. Le fichier et la commande vont dans « Vérification manuelle » de la PR ; sans collection, l'issue n'est pas prête pour la validation.
- **I4. Arrêt avant commit.** Diff, résultat de la mutation (hors epic) et résumé de la review présentés. 🧍 **Validation n°2** : relecture du diff et test manuel.
- **I5. PR**, après accord : commit, push, PR vers la feature branch de l'epic, sections « Code review » et « Tests » remplies. **Liée à son issue, sans exception** : « Closes #N » dans le corps ET `(#N)` dans le titre, relu dans la même réponse (`gh pr view --json title,body,closingIssuesReferences`). Vers une branche d'epic, le lien de fermeture reste vide par construction : on vérifie que « Closes #N » est dans le corps, sinon on corrige tout de suite. Le corps ne suffit pas : la PR doit aussi être liée sur le board (voir Board). `resolving-merge-conflicts` si nécessaire, `handoff` si la session s'allonge.

### Board

Le board suit le travail, un geste à la fois, au moment où il a lieu (jamais en différé, jamais « à la fin ») : début de l'issue → **In progress** ; PR ouverte → **In review**, dans la même réponse que l'ouverture ; PR mergée dans la feature branch → **In epic** ; epic mergée dans la branche par défaut → **Done**. « Done » seulement à ce dernier moment : celui que le board pose seul au merge vers une branche d'epic est faux, on le corrige.

- **Qui pose la colonne.** Idéal : une Action du repo (`board.yml`) lit chaque événement de PR et pose la colonne de la PR et de ses issues (brouillon → In progress, ouverte → In review, mergée dans `epic/<slug>` → In epic, mergée dans la branche par défaut → Done, avec « PR liée : #P » posté dans l'issue). Si le repo n'en a pas, propose-la en issue d'outillage ; en attendant, pose la colonne à la main par une mutation GraphQL (`updateProjectV2ItemFieldValue`, ids du Project relevés dans la doc du repo), une seule requête pour plusieurs cartes, **sans relecture derrière** : une erreur s'affiche. Les workflows intégrés du Project qui posent « Done » au merge ou à la fermeture se coupent, sinon ils écrasent « In epic ».
- **Lectures.** **Jamais `gh project item-list`** : il charge toutes les cartes, et deux ou trois runs déclenchent la limite secondaire de GitHub, après quoi toute commande `gh project` échoue un moment. On lit la colonne d'une carte avec `gh issue view <N> --json projectItems` (ou `gh pr view`), aux points de contrôle : reprise d'une epic, avant la PR d'epic, et chaque fois qu'on affirme à Olivier l'état du board. On affirme la colonne lue, pas celle qu'on croit avoir posée.
- **Écart.** Une carte qui retarde sur son issue se corrige sur-le-champ, pas en fin de session. À la reprise d'une epic et avant sa PR, on balaie carte par carte : chaque issue a sa PR sur le board, dans la même colonne qu'elle.
- **La PR est sur le board, liée à son issue**, dans la même réponse que son ouverture. L'Action ou l'auto-ajout du Project l'y met : lis `gh pr view <P> --json projectItems` et n'appelle `gh project item-add <n°> --owner <owner> --url <url de la PR>` (un petit appel) que si elle manque. Sa carte prend la colonne de son issue. « Linked pull requests » se lit avec `gh issue view <N> --json closedByPullRequestsReferences` ; vide (fréquent vers une branche d'epic), on poste dans l'issue « PR liée : #P » (l'Action le fait seule quand elle existe). On ne dit « liée » qu'après avoir lu les deux : la carte de l'issue dans la bonne colonne ET la PR sur le board dans la même colonne.

### Périmètre, contrat d'API, versions

- Une PR touche l'app que son issue nomme (api, web, mobile…). Si elle change le contrat d'API (le snapshot OpenAPI), elle régénère aussi les types des clients et les adapte dans la même PR : la CI le vérifie.
- Un seul numéro pour tout le repo, porté par un tag `vX.Y.Z` sur la branche de production (`main`). Les règles sont dans l'ADR du repo, qui prime ; sans cet ADR, signale-le sans l'inventer. `develop` → `main` se merge en merge commit, jamais en squash.

### Fin d'epic, avant la relecture et le merge dans la branche par défaut

- **Récap** : pour chaque issue, sa PR mergée (numéro, ce qui change), ou « non livrée » et pourquoi ; ce qui est reporté (issue créée), les écarts à la maquette, à l'issue, aux ADR. Une issue n'est faite que si sa PR est mergée dans la feature branch : on vérifie, on ne se fie ni à l'état fermé de l'issue ni à la colonne « Done ».
- **Procédure de test locale**, courte et exécutable : prérequis (commandes réelles), **la commande de fixtures de l'epic** (en local et sur dev), comptes de seed, un parcours par fonctionnalité (qui fait quoi, ce qui doit s'afficher), un cas de refus, et ce qui n'a pas été vérifié à la main.
- **Mutation de l'epic**, une fois, avant d'ouvrir la PR d'epic : pour chaque app touchée, sur le diff de la feature branch contre la branche par défaut (voir Tests). Les tests qui tuent un survivant se commitent sur la feature branch.
- **Résultats** : run complet de chaque app touchée, mutation de l'epic, CI de la PR d'epic. 🧍 **Validation n°3** : pas de merge sans accord explicite.
- **Apprendre de l'epic**, après le récap et avant la PR d'epic : l'agent s'arrête et donne au développeur les deux lignes à taper, `/pstack:reflect` puis `/pstack:correct` en rapport seul (texte exact dans le skill `epic-end`). Le backlog de `reflect` va en issues GitHub (dépôt du plugin pour le workflow, repo pour le reste) ; les classes d'erreurs retenues dans le rapport de `correct` deviennent des issues d'encodage. Le commentaire « Fin d'epic » cite ce qu'ils ont produit.
- **Commentaire « Fin d'epic »** dans l'issue de l'epic, dès que toutes les issues sont développées et avant le merge, mis à jour au fil des correctifs : ce qui a été fait (le récap, une ligne par issue avec sa PR) et ce qui doit être testé (procédure, comptes, non vérifié, résultats). La PR d'epic reprend le même contenu et renvoie vers l'issue ; les deux ne divergent pas.
- **Commentaire « Recette »**, validée par le développeur, dans l'issue de l'epic, avec des cases à cocher : un titre par parcours (avec les numéros des issues), une case `- [ ]` par constat, numérotée (A1, A2…), et ce qui doit être vrai après « Attendu » ; la branche, les adresses, les comptes (sans mot de passe), les données de départ, les cas de refus, le non vérifié à la main. Les tests de l'agent ne la remplacent pas : seul l'agent testeur (D3) peut cocher, uniquement les cases qu'il a réellement jouées, avec sa preuve et la marque « (agent) » ; le développeur finit les autres et relit les coches de l'agent. Pas de merge tant que les cases ne sont pas cochées ou les écarts traités.

### Tests : où se joue quoi

- **Plan** : chaque issue a un « Plan de tests » unitaire / fonctionnel / e2e, défini au grill s'il manque. Toute feature couvre les 3 niveaux pour les couches qu'elle touche ; un niveau omis est justifié dans la PR. Jamais de test désactivé, supprimé ou affaibli pour passer au vert.
- **Filtre de tests** : chaque test écrit, modifié ou gardé casse quand le comportement casse et tient quand seul l'intérieur change. C'est le principe pstack `principle-test-behavior-not-implementation`, qui ne se lance qu'à la main : l'agent lit le fichier amont (`"${CLAUDE_PLUGIN_ROOT}/scripts/upstream-skill.sh" pstack@cursor-plugins principle-test-behavior-not-implementation`) avant d'écrire les tests d'une issue, et l'applique de nouveau à la relecture, aux tests du diff et à ceux qui couvrent le code modifié. Un test qui ne passe pas le filtre se réécrit ou se retire. La PR nomme les tests retirés ou réécrits, et pourquoi.
- **Boucle de travail (local)** : le test en cours, puis le dossier ou la suite touchés (`--filter`, un dossier, la suite la plus rapide : unitaire d'abord). Quelques secondes, à chaque modification ; jamais la suite complète à chaque correction.
- **Mutation (local, une fois par epic)** : jouée à la fin de l'epic, avant sa PR, sur le diff de l'epic contre la branche par défaut ; pas à chaque issue, c'est trop énergivore. Une issue sans epic la joue après le vert du TDD et avant `code-review`. 100 % de MSI sur le diff, dans chaque app touchée (Infection côté PHP, StrykerJS côté JS/TS ; commandes et base du diff dans la doc du repo, `docs/agents/mutation-testing.md` ou l'ADR). Un survivant se tue par un test de comportement, jamais par un test qui fige l'implémentation, ou se justifie par une exception écrite dans le code, avec sa raison. Les mutants non couverts comptent comme échappés : modifier une ligne sans test unitaire oblige à lui en écrire un dans la même PR. Une PR qui retire ou relâche une assertion l'explique dans sa description. Si le repo a suspendu la porte de la CI (coût), la règle reste jouée en local. Si l'outil manque, c'est une issue d'outillage.
- **E2E** : seulement le ou les parcours principaux de la feature, contre la vraie API e2e, sans rien stubber (sauf ADR contraire). Côté mobile : Maestro dans Expo Go ; ce que joue chaque plateforme (par exemple Android tout, iOS les parcours sans photo) est fixé par l'ADR mobile du repo.
- **Avant la review (local)** : un seul run complet de tout ce qu'exécute la CI (lint, typecheck, architecture, toutes les suites), lancé **en arrière-plan** pendant la relecture du diff. Sa durée n'est jamais une raison de le sauter.
- **CI** : aucune sur une PR d'issue vers la feature branch d'une epic (voir E6) ; sur une PR vers la branche par défaut (issue sans epic) la suite complète, comme filet et non comme boucle (un échec découvert là coûte un aller-retour) ; sur la PR d'epic, la suite complète plus les e2e de l'epic. À éviter : ne jouer les tests qu'à la CI, et sélectionner les suites par diff en CI sans garde-fou (le RBAC et le contrat d'API touchent tout).
- Si les suites ne sont pas séparées par coût (unitaire / intégration / fonctionnel) ou si le run complet dépasse quelques minutes, propose deux issues d'outillage : séparer les suites, exécuter en parallèle (une base par processus).

### Preuve et review

Repris de Superpowers (`verification-before-completion`, `receiving-code-review`).

- **Preuve avant affirmation.** Aucun « c'est fait », « ça passe », « corrigé », « lié » sans la commande qui le prouve, lancée dans le message même : lis sa sortie complète et son code de sortie, puis affirme avec la preuve. Un run précédent, un « devrait passer » ou le rapport d'un sous-agent ne suffisent pas : on vérifie le diff. Un test de non-régression se prouve en rouge puis en vert (retire le correctif, il doit échouer). Une exigence se prouve ligne à ligne contre l'issue, pas par « les tests passent ». Rien n'est commité, poussé ni ouvert en PR avant cette preuve.
- **Recevoir une review** (d'Olivier, de `code-review`, d'un relecteur externe) : lis tout, reformule, vérifie contre le code avant d'implémenter. Un point flou arrête tout : on demande avant d'en implémenter un seul. Une suggestion fausse pour ce code, ou contraire à une décision d'Olivier, se contredit avec la raison technique. Pas d'accord de façade (« tu as raison ! ») : on corrige et on montre. Ordre : bloquants, simples, complexes ; un point à la fois, testé. « Faire proprement » ce que personne n'appelle : on cherche l'usage, sinon on propose de le retirer. Un commentaire inline GitHub reçoit sa réponse dans son fil (`gh api repos/{owner}/{repo}/pulls/{pr}/comments/{id}/replies`), pas en commentaire de PR.

### Délégation à des agents

Un agent part sans contexte et peut rendre une conclusion fausse sur un ton sûr. On lui donne un brief complet (objectif, issues et fichiers à lire, ce qui est déjà écarté, format du rendu), et la session principale **relit son résultat contre les sources** avant de l'affirmer (voir Preuve avant affirmation). On ne délègue jamais une validation 🧍, un commit, un merge ni l'implémentation d'une issue, qui vit dans le contexte de sa session. Les agents lisent, rédigent et testent ; la session principale vérifie, corrige et publie.

- **D1. Récap de fin d'epic** (lecture seule). Entrée : l'issue d'epic et son slug. L'agent liste les issues (`gh issue list --label epic:<slug> --state all`), trouve pour chacune la PR mergée dans `epic/<slug>`, et rédige dans un fichier de travail, sans rien publier : le récap (PR, ce qui change, « non livrée » et pourquoi), les écarts à la maquette, à l'issue et aux ADR, la procédure de test locale (prérequis, commande de fixtures, comptes, un parcours par fonctionnalité, un refus, le non vérifié) et le brouillon de « Recette ». La session principale recoupe chaque numéro de PR et chaque affirmation avec `gh pr view`, puis poste « Fin d'epic » et « Recette ».
- **D2. Balayage du board** (lecture seule, petit modèle). À la reprise d'une epic et avant sa PR : pour chaque issue, l'agent lit sa carte (`gh issue view <N> --json projectItems,closedByPullRequestsReferences`) et sa PR (`gh pr view <P> --json state,baseRefName,projectItems`), et rend un tableau des écarts : colonne attendue contre colonne lue, PR absente du board, lien manquant. Jamais `gh project item-list`. La session principale corrige.
- **D3. Testeur de recette.** L'agent joue le commentaire « Recette » comme un testeur, sur l'environnement qu'il indique.
  - Entrée : l'issue d'epic, son commentaire « Recette », la commande de fixtures, les comptes (mots de passe lus dans l'environnement, jamais affichés ni écrits). Avant de jouer, il vérifie qu'aucune autre session ne joue une suite e2e ou Maestro, et il compte le budget du limiteur de connexions.
  - Case par case, dans l'ordre, il fait les gestes du parcours (navigateur Playwright ou appels API) et compare à « Attendu » :
    - **réussi** : il coche `- [x]` et ajoute sa preuve (ce qu'il a vu, la route, la capture, la valeur) avec « (agent) » ;
    - **échec** : il laisse `- [ ]` et écrit « ✗ constat : » (étapes, obtenu, attendu). Il ne corrige rien ;
    - **bloqué** (environnement inaccessible, donnée manquante, compte sans le droit voulu, geste physique ou appareil, « Attendu » ambigu, limiteur épuisé) : il s'arrête sur cette case, la laisse `- [ ]` avec « ⏸ à Olivier : » (la raison, l'état exact de l'environnement, où reprendre) et lui rend la main. Il peut continuer les parcours qui n'en dépendent pas, jamais ceux qui en dépendent.
  - Il ne coche jamais une case qu'il n'a pas jouée et n'en déduit aucune d'une autre. Il met à jour le commentaire « Recette » en place (`gh api -X PATCH repos/<owner>/<repo>/issues/comments/<id>`), jamais un nouveau commentaire, et rend un résumé : cochées, échecs, bloquées.
  - Le développeur finit les cases restantes et relit les coches de l'agent. 🧍 La validation n°3 ne change pas : pas de merge sans son accord explicite.

### Garde-fous outillés

Une règle qui compte ne tient pas à une phrase de `CLAUDE.md` : l'agent l'oublie, ou la lit autrement. Ce qui peut se vérifier par une commande se vérifie par une commande ; ce qui engage le développeur passe par une confirmation. Ces garde-fous vivent dans le **plugin `dev-workflow`**, installé une fois par machine : ils ne se copient plus dans les repos, et une correction faite dans le plugin atteint tous les repos. Ils ne s'activent que dans un repo qui a `.claude/dev-workflow.json` (modèle : `${CLAUDE_PLUGIN_ROOT}/templates/dev-workflow.json`).

- **Hook `PreToolUse` sur `Bash`** (`hooks/guard-validation.sh` du plugin) : décision `ask` avant `git commit`, `git push`, `gh pr create|merge|ready`, `gh issue close`. Elle l'emporte sur les règles `allow`, donc ces commandes ne figurent pas dans `permissions.allow`. C'est l'application de « 🧍 pas de commit sans accord ».
- **Hook `SessionStart`** (`hooks/welcome.sh` du plugin) : quelques règles courtes et la branche courante, rien de plus. Le détail vit dans `CLAUDE.md` et les skills, chargés à la demande.
- **Skill `/dev-workflow:open-pr`** et son script `pr-check.sh <PR>` : contrôle `(#N)`, `Closes #N`, cartes de la PR et de l'issue, colonne commune, PR liée. Sort en 1 au premier écart. « Liée » ne s'affirme qu'après un 0.
- **Skill `/dev-workflow:epic-end`** et son script `epic-sweep.sh <slug>` : balayage des cartes de l'epic en une requête GraphQL aliasée, sortie en 1 si une carte contredit sa PR. Il remplace l'agent D2 pour le balayage (D2 reste utile sans script).

Restent propres à chaque repo, dans son `.claude/` :

- **Hook `PostToolUse` sur `Write|Edit`** (`format.sh`, modèle dans `${CLAUDE_PLUGIN_ROOT}/templates/claude/hooks/format.sh`) : le formateur de l'app qui porte le fichier. À adapter à la stack relevée à l'étape 1.
- **Pas de hook `Stop` qui rejoue la suite complète** : il contredit « boucle de travail = le test en cours, un seul run complet avant la review ».

Les scripts déduisent le dépôt de `gh repo view`, et lisent le reste dans `.claude/dev-workflow.json` : nom du projet, développeur, langue, branche par défaut, préfixe des branches d'epic, owner et n° du Project, noms des colonnes. Aucun nom en dur dans le plugin.

**Toutes les 2 ou 3 epics** : `improve-codebase-architecture`. 🧍 Le développeur choisit les refactos.

## Étapes

### 1. Inspecter le repo (lecture seule)
- `CLAUDE.md`, `README`, `CONTRIBUTING`, `CODING_STANDARDS`, les ADR (`docs/adr/` ou équivalent) et les templates `.github/`.
- La stack et les commandes réelles : `package.json`, `composer.json`, `Makefile`, `pyproject.toml`… Relève les commandes de lint, typecheck, tests unitaires, fonctionnels, e2e et mutation **telles qu'elles existent**.
- L'outillage de test déjà en place, niveau par niveau, et la CI (`.github/workflows/`).
- Le tracker et ses conventions : format des titres, labels (`epic:*`), milestones, branche par défaut ; le Project et son Action de board, s'ils existent.
- Si le repo fait partie d'un ensemble multi-repos (api, web, mobile…), repère-le et note les liens.
- `.claude/` : `settings.json`, hooks et skills de projet existants, dont les skills `verify-*` (vérification formelle) et les modèles qu'ils lancent. Un gabarit hérité d'un autre projet est fréquent (outils d'une autre stack, hook `Stop` qui rejoue tout) : compare-le aux commandes réelles. Vérifie aussi `.gitignore` : un `.claude/` ignoré en bloc fait que hooks et skills ne sont ni relus ni partagés avec les worktrees.
- Vérifie que les skills Matt Pocock sont disponibles. Sinon, signale-le et indique l'installation : https://github.com/mattpocock/skills.

**Une décision documentée dans un ADR prime sur ce skill.** Si un ADR contredit une règle ci-dessus (par exemple le choix d'un outil de test), garde l'ADR et signale l'écart. Ne le renverse jamais en silence.

### 2. Proposer, sans écrire
Présente au développeur :
- le tableau des tests par niveau (unitaire / fonctionnel / e2e) pour chaque couche du repo, avec l'outil **en place** ou, s'il manque, l'outil recommandé :
  - Symfony / API Platform : PHPUnit ; `ApiTestCase` + Foundry + `dama/doctrine-test-bundle`.
  - React web : Vitest + React Testing Library (+ MSW) ; Playwright.
  - React Native / Expo : Jest (`jest-expo`) + React Native Testing Library (+ MSW) ; Maestro pour le natif (Playwright sur la cible web possible pour les parcours purement React + réseau).
  - Autre stack : l'équivalent standard de l'écosystème, à justifier.
- les manques à combler : outil de test ou de mutation absent, template de PR absent, Action de board absente, etc. Propose de les transformer en issues plutôt que de les régler ici ;
- le diff exact des fichiers que tu vas créer ou modifier.

🧍 **Attends l'accord explicite avant d'écrire quoi que ce soit.**

### 3. Écrire (après accord)

**`CLAUDE.md`** : ajoute (ou mets à jour) une section `## Workflow de développement`, sans toucher au reste du fichier. C'est la version condensée de « Le workflow à installer » : **chaque règle y figure, sans en perdre ni en inventer**, à l'impératif et en phrases courtes, avec les valeurs du repo à la place de tout ce qui dépend du projet. Pas de copie mot pour mot. Sous ces titres :

- une ligne d'intro : « Skills Matt Pocock. Une epic = grill-with-docs sur le lot ; une issue = une session `implement`. » ;
- `### Par epic` : feature branch, colonnes du board, fixtures (avec les commandes de scène du repo), parallélisation des issues, pas de CI vers l'epic ;
- `### Par issue` : grill et maquettes, branche, mutation avant la review (hors epic), arrêt avant commit, PR liée à l'issue, board, Postman, périmètre et contrat d'API ;
- `### Fin d'epic` : mutation de l'epic, récap, procédure de test, commentaires « Fin d'epic » et « Recette », accord avant merge, « faite » = PR mergée dans l'epic ;
- `### Preuve et review`, `### Délégation` (D1 à D3), `### Tests` (dont le filtre de tests et, si le repo a un skill `verify-*`, la vérification formelle), `### Versions` ;
- `### Commandes` : les commandes réelles de l'étape 1, et les noms que seul le repo connaît (scène de dev, scène de recette, doc de mutation, snapshot OpenAPI, branche de production, ids du Project).

**`.claude/`** (voir « Garde-fous outillés ») : vérifie que le plugin `dev-workflow` est installé (`claude plugin list`), sinon donne sa commande d'installation (README de ce dépôt). Écris `.claude/dev-workflow.json` à partir de `${CLAUDE_PLUGIN_ROOT}/templates/dev-workflow.json` et remplis chaque clé : nom du projet, prénom du développeur et langue (demande-les s'ils ne se lisent nulle part), branche par défaut et préfixe des branches d'epic relevés à l'étape 1, owner, n°, id et id du champ Status du Project, noms et ids réels des colonnes (une requête GraphQL sur le Project, ou la doc du repo). Aucune valeur du gabarit ne reste. Ajoute un `format.sh` adapté à la stack. Écris ou corrige `settings.json` : `permissions.allow` avec les commandes réelles de l'étape 1 (sans `git commit`, `git push` ni `gh pr create|merge`), le seul hook `format.sh` (les deux autres viennent du plugin), aucun hook `Stop` de suite complète. Si le repo a d'anciennes copies (`.claude/hooks/guard-validation.sh`, `welcome.sh`, `.claude/skills/open-pr`, `epic-end`), propose de les retirer : elles doubleraient les hooks du plugin. N'écrase pas un `settings.json` existant : montre le diff à l'étape 2. Joue `${CLAUDE_PLUGIN_ROOT}/skills/open-pr/scripts/pr-check.sh <PR>` sur une PR récente et `${CLAUDE_PLUGIN_ROOT}/skills/epic-end/scripts/epic-sweep.sh <slug>` sur une epic existante, depuis le repo, avant de livrer. Si `.gitignore` exclut `.claude/`, propose de n'ignorer que `settings.local.json` et `worktrees/` : les skills `verify-*` en particulier restent versionnés.

**`.github/pull_request_template.md`** : crée-le s'il n'existe pas. S'il existe, ajoute seulement les sections et les lignes manquantes :

```
Closes #

## Ce qui change

## Code review
- Points relevés (Standards / Spec) :
- Corrigés :
- Non corrigés, et pourquoi :

## Tests
| Niveau | Tests ajoutés / modifiés | Résultat |
|---|---|---|
| Unitaire | | |
| Fonctionnel | | |
| E2E | | |
| Mutation | | |

Mutation (hors epic ; dans une epic, au récap de fin d'epic) : le MSI du diff par app touchée, et les exceptions posées avec leur raison.
Vérification formelle (diff qui touche du code couvert) : <skill `verify-*`, résultat>
Tests retirés ou réécrits par le filtre de tests : <lesquels, et pourquoi>
Assertion retirée ou relâchée : <laquelle, et pourquoi>

Niveau non applicable : <lequel, et pourquoi>

## Vérification manuelle
```

**Template d'issue** (`.github/ISSUE_TEMPLATE/feature.md`), seulement si le repo n'en a pas. Il reprend les conventions de titres et de labels relevées, avec les sections : Contexte, Critères d'acceptation, Plan de tests (unitaire / fonctionnel / e2e), Hors périmètre.

### 4. Livrer
- Montre le diff final et attends l'accord. Puis commit sur une branche `chore/dev-workflow` (depuis la branche par défaut : ce n'est pas une epic) et PR qui suit le nouveau template.
- **Vérification formelle, proposée une fois.** Si le repo n'a aucun skill `verify-*`, propose une seule fois, sans insister, de lancer `/pstack:create-formal-verification-skill` sur la promesse la plus forte du repo : celle dont la casse fait le plus de mal et que les tests atteignent le moins. C'est le développeur qui le tape (le skill ne se lance qu'à la main), dans une issue à part. Le modèle va dans le code du repo, près de l'app qu'il couvre ; le skill `verify-*` généré se versionne (voir `.gitignore` à l'étape 3).
- Termine par un récapitulatif court : ce qui est installé, les manques détectés (avec les issues proposées ou créées), et la prochaine action, à savoir lancer `grill-with-docs` sur la prochaine epic.

## Règles
- Ne supprime ni ne réécris aucun contenu existant de `CLAUDE.md`, des templates ou des ADR : tu ajoutes seulement.
- N'installe aucune dépendance de test dans ce skill. Les outils manquants deviennent des issues.
- Repo multi-repos : lance le skill dans chaque repo séparément et garde les sections cohérentes entre eux.
