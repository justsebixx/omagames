# SAE BUT 3

## Composition de l'équipe

_Renseignez la composition de votre équipe._

## Omagames

| Nom              | Prénom               | Parcours |
|------------------|----------------------|----------|
|Godet             |Adrien                |B-Res1-1  |
|DELAVENNE         |Baptiste              |A-Dev1-1  |
|POLIN             |Thibaut               |C-BD2     |
|DA NASCIMIENTO    |Theo                  |A-Dev1-1  |
|CIUTA             |Sebastian-Cristian    |A-Dev1-1  |

## Sujet

Développement:

L’équipe de développement commencera par réaliser des maquettes dans Figma pour voir à quoi la plateforme va ressembler et vérifier que tout est simple à utiliser. Elle définira ensuite une charte graphique (nom et logo), puis produira les images, animations et autres éléments visuels des mini‑jeux. Le développement se fera avec Godot Engine (gratuit, 2D/3D) et le code sera versionné sur GitHub. Nous proposerons une interface permettant de se connecter à son compte soit avec un identifiant et un mot de passe, soit via un QR code à scanner. Un système d’authentification à deux facteurs renforcera la sécurité des comptes. Ensuite, nous proposerons un écran d’accueil avec le compte connecté et les mini‑jeux disponibles. Nous veillerons à écrire un code propre, performant, maintenable et économe en énergie (Green IT), dans une démarche d’amélioration continue. Les mini‑jeux seront développés en GDScript, le langage de Godot Engine, proche de Python.

Réseau:
L’équipe réseau choisira un hébergeur (OVH, Ionos ou autre) qui offre un bon prix et de bonnes performances. Les serveurs seront mis dans des conteneurs (Docker) pour les démarrer, mettre à jour et dupliquer facilement. Pour le système de surveillance nous allons probablement utiliser Grafana qui vérifiera que tout marche bien et détectera vite les pannes ou ralentissements et affichera la charge actuelle des serveurs. Il y aura aussi un matchmaking pour regrouper les joueurs de niveau proche afin d’équilibrer les parties entre les joueurs débutants et avancés et un système de groupes pour jouer entre amis.

Base de données:

L’équipe BDD est en charge de la conception de la base de données qui servira au stockage des différentes informations. Au départ, le BDD va s’occuper de réaliser le modèle conceptuel (MCD), le modèle logique (MLD) et le schéma physique (MPD). Nous allons utiliser la technologie PostgreSQL (open source et gratuite), qui servira à stocker les comptes (adresses e‑mail, mots de passe sécurisés) et la progression des joueurs. Une base NoSQL (technologie à choisir plus tard) sera utilisée pour les sessions, les logs et les lobbies, car ces données changent vite et constamment. Nous allons utiliser également Looker Studio qui affichera des statistiques en temps réel (joueurs actifs, utilisation, etc.).
