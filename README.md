# dev-workflow

Mon workflow de développement avec Claude Code, versionné, sous forme de plugin.

Il s'appuie sur les skills de [Matt Pocock](https://github.com/mattpocock/skills) et ajoute mes règles :
une epic par lot d'issues, des validations humaines, des tests à trois niveaux, une PR liée à son issue,
un board qui suit le travail.

## Contenu

| Chemin | Rôle |
|---|---|
| `.claude-plugin/` | Le manifeste du plugin (`plugin.json`, avec ses dépendances `mattpocock-skills` et `pstack`) et sa marketplace (`marketplace.json`). |
| `skills/setup-dev-workflow/SKILL.md` | Le skill qui installe le workflow dans un repo (`CLAUDE.md`, config, template de PR, template d'issue). C'est aussi la **seule source** des règles. |
| `skills/open-pr/`, `skills/epic-end/` | Ouvrir une PR et finir une epic, avec leurs scripts de vérification (`pr-check.sh`, `epic-sweep.sh`). |
| `hooks/` | Les garde-fous de session : `guard-validation.sh` (confirmation avant commit, push, PR, merge, fermeture d'issue), `welcome.sh` (rappel des règles) et `upstream-check.sh` (contrôle des skills amont, voir plus bas). Inactifs dans un repo sans `.claude/dev-workflow.json`. |
| `upstream.json` | Les skills amont que le cycle appelle, par plugin. Le seul endroit où on les nomme. |
| `skills/save/` | `/dev-workflow:save` : enregistrer la session pour la reprendre dans une session neuve (fiche `REPRISE.md`, copie du non commité, mémoire), sans rien commiter. Appelé à la main seulement. |
| `skills/blast-radius/` | L'enveloppe du `blast-radius` de pstack : le modèle peut la lancer (l'amont ne le permet pas), elle lit le fichier amont à chaque appel et écarte l'`arena`. Déclenchée par `issue-scope.sh --shared`. |
| `scripts/config.sh` | La lecture de `.claude/dev-workflow.json`, partagée par les hooks et les scripts. |
| `scripts/upstream-skill.sh` | Le chemin du `SKILL.md` d'un skill amont installé, lu dans `installed_plugins.json` (le cache est versionné). |
| `templates/` | Ce qui reste propre à chaque repo : le modèle de config (`dev-workflow.json`) et le hook `format.sh`, à adapter à la stack. |
| `tests/` | Les tests des hooks, des scripts et du manifeste : `bash tests/run.sh`. |

## Le flow en bref

1. **Une fois par machine** : installer le plugin (ci-dessous).
2. **Une fois par repo** : `/dev-workflow:setup-dev-workflow`, puis `setup-matt-pocock-skills`.
3. **Par epic** : `grill-with-docs` sur le lot, `to-tickets` si le découpage est mauvais, une branche `epic/<slug>`, des fixtures pour tester sur dev.
4. **Par issue** : `implement` (TDD, `code-review` ; la mutation se joue une fois par epic, sauf hors epic), arrêt avant commit, PR « Closes #N » vers l'epic, sans CI ; plusieurs issues indépendantes peuvent se mener en parallèle.
5. **Fin d'epic** : récap, procédure de test, recette à cases à cocher, accord avant le merge.
6. **Toutes les 2 ou 3 epics** : `improve-codebase-architecture`.

Les détails, les agents délégués (D1 à D3) et les règles de test, de board et de preuve sont dans le skill.

## Installer

### Les amonts, une fois par machine

Deux plugins, chacun depuis le dépôt de son auteur, jamais copiés ni modifiés ici :
[Matt Pocock](https://github.com/mattpocock/skills) et [pstack](https://github.com/cursor/plugins/tree/main/pstack)
(Lauren Tan, Cursor). Une seule installation de chacun : deux plugins du même nom se masquent, et la
session tourne alors sur une version qu'on n'a pas choisie.

```bash
claude plugin marketplace add mattpocock/skills
claude plugin install mattpocock-skills@mattpocock
claude plugin marketplace add cursor/plugins
claude plugin install pstack@cursor-plugins
```

L'auto-update est coupé par défaut pour une marketplace tierce. On l'active dans `~/.claude/settings.json`,
sur l'entrée de chaque marketplace (la CLI n'a pas d'option pour ça ; `/plugin` > Marketplaces le fait aussi) :

```json
"extraKnownMarketplaces": {
  "mattpocock": { "source": { "source": "github", "repo": "mattpocock/skills" }, "autoUpdate": true },
  "cursor-plugins": { "source": { "source": "github", "repo": "cursor/plugins" }, "autoUpdate": true }
}
```

Puis, dans une session neuve : `/pstack:setup-pstack`. Il écrit `~/.claude/rules/pstack-models.md` (un
modèle par rôle ; sous Claude Code, Grok n'existe pas : les rôles « code » prennent le modèle de la session).

Vérifier : `claude plugin list` montre une seule entrée `mattpocock-skills` et une entrée `pstack`.

### Ce dépôt

```bash
claude plugin marketplace add petite-olive-verte/dev-workflow
claude plugin install dev-workflow@dev-workflow
```

L'installation ajoute aussi ses dépendances, `mattpocock-skills@mattpocock` et `pstack@cursor-plugins`,
si elles manquent (la marketplace les autorise par `allowCrossMarketplaceDependenciesOn`).

Le dépôt est privé : git l'atteint avec les identifiants de la machine (clé SSH ou `gh auth setup-git`),
sans token à part. L'auto-update en arrière-plan passe par le même chemin, sans invite ; s'il échoue,
c'est en silence et l'ancienne version reste. Pour l'activer, dans `~/.claude/settings.json` :

```json
"extraKnownMarketplaces": {
  "dev-workflow": { "source": { "source": "github", "repo": "petite-olive-verte/dev-workflow" }, "autoUpdate": true }
}
```

Une machine qui avait l'ancienne installation par lien symbolique la retire, sinon deux
`setup-dev-workflow` se répondent : `rm ~/.claude/skills/setup-dev-workflow`.

## Configurer un repo

`/dev-workflow:setup-dev-workflow` écrit `.claude/dev-workflow.json` à partir de `templates/dev-workflow.json` :

| Clé | Rôle | Défaut si absente |
|---|---|---|
| `name` | Le nom du projet, dans l'accueil de session | « de développement » |
| `developer` | Qui valide, nommé dans les confirmations | « le développeur » |
| `language` | La langue des échanges | « la langue du repo » |
| `defaultBranch` | La branche où une PR mergée vaut « Done » | `main` |
| `epicBranchPrefix` | Le préfixe des branches d'epic | `epic/` |
| `project.owner`, `project.number` | Le GitHub Project du board | — |
| `project.id`, `project.statusFieldId` | Les ids GraphQL du Project et de son champ Status, pour déplacer une carte | — |
| `columns.inProgress`, `inReview`, `inEpic`, `done` | Les noms des colonnes du board | `In progress`, `In review`, `In epic`, `Done` |
| `columnIds.inProgress`, `inReview`, `inEpic`, `done` | Les ids de ces colonnes | — |
| `apps` | Le dossier de chaque app (`{"web": "web/"}`), pour le critère « une seule app » du tri | — (critère incertain) |
| `triage.labels.simple`, `triage.labels.complex` | Les labels du tri | `simple`, `complexe` |
| `triage.paths.contract`, `migrations`, `rights`, `shared` | Les chemins des critères 2 à 4 du tri : préfixes, `*` et `**` acceptés | — |

Le tri se vérifie sur un diff avec `scripts/issue-scope.sh [<base>]` : sortie 0 si les critères 1 à 4
tiennent, 1 si l'un tombe ou reste incertain (les critères 5 et 6 restent à juger).

Une valeur vide ou absente prend le défaut ; les défauts vivent dans `scripts/config.sh`. Le dépôt GitHub
n'est pas dans la config : les scripts le lisent avec `gh repo view`, depuis le répertoire courant.

Sans ce fichier, les hooks se taisent et les scripts refusent de tourner (sortie 2), avec un message qui le dit.

## Mettre à jour

On modifie ce dépôt, on lance `bash tests/run.sh`, on commite et on pousse sur `main`. Le plugin n'a
pas de numéro de version : chaque commit de `main` en est une, et les machines en auto-update la
reçoivent au démarrage d'une session.

## Ce que le cycle prend à pstack

Le cycle appelle des skills de [pstack](https://github.com/cursor/plugins/tree/main/pstack), lus dans le
plugin installé, jamais copiés. Ils ne se lancent qu'à la main (`disable-model-invocation`) : le
développeur les tape, ou le plugin lit le fichier amont pour l'agent. Leur liste est dans `upstream.json`,
leurs règles dans `setup-dev-workflow`. En plus de `blast-radius`, `reflect` et `correct`, deux méthodes
viennent de pstack :

- **la vérification formelle** : `create-formal-verification-skill` écrit le modèle d'une promesse du repo
  et un skill `verify-*` propre au repo, que l'agent suit quand un diff touche le code couvert ;
  `maintain-formal-verification-skill` remet le modèle en phase avec le code ;
- **le filtre de tests** : `principle-test-behavior-not-implementation`, qui ne garde que les tests qui
  cassent quand le comportement casse et tiennent quand seul l'intérieur change.

Un test vérifie que chaque skill pstack nommé par le plugin (`/pstack:<nom>` ou
`upstream-skill.sh pstack@cursor-plugins <nom>`) figure dans `upstream.json`.

## Les amonts qui bougent

Matt Pocock et pstack se mettent à jour seuls. À chaque démarrage de session, dans un repo configuré,
`upstream-check.sh` compare les plugins installés à `upstream.json` et à l'état de la session précédente
(rangé dans `${CLAUDE_PLUGIN_DATA}`, hors des dépôts) :

- un skill de `upstream.json` introuvable, ou un amont désinstallé : un « ✗ » qui le nomme, en tête,
  affiché à l'utilisateur à chaque session tant que ça dure ;
- une nouvelle version, des skills ajoutés ou retirés : une ligne par amont, dite une seule fois ;
- rien de changé : rien.

Quand un skill appelé disparaît, on adapte le cycle (et `upstream.json`), ou on fige cet amont le temps
de s'adapter. Le contrôle ne lit que des fichiers locaux (environ une seconde) et ne bloque jamais la session.
