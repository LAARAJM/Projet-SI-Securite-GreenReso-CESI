# GreenReso – concevoir et sécuriser le système d'information d'une PME

Projet du bloc **Réseaux, systèmes d'information et sécurité** – FISE Informatique A3, CESI Strasbourg (novembre 2026). Travail d'équipe de 3.

*English summary below.*

## Le contexte

GreenReso est une PME fictive : **40 salariés, 5 services** (direction, RH, comptabilité, commerce, support) répartis sur **3 sites**. Son système d'information a grandi sans plan : pas de gestion centralisée des comptes, des postes en Wi-Fi sans structure réseau, des sauvegardes manuelles sur disques externes, des clés USB personnelles, aucune politique de mots de passe, des droits gérés à la main… et un fichier client a déjà fuité.

Notre mission : proposer une infrastructure cible, la monter en maquette et sensibiliser les salariés.

## Ce que nous avons fait

| Problème | Solution |
|---|---|
| Pas de gestion unifiée des utilisateurs | Domaine **Active Directory** `greenreso.local` avec DNS |
| Postes en Wi-Fi, pas de structure réseau | **Un VLAN par service**, plan d'adressage, DHCP, switch de niveau 3 |
| 3 sites à relier | **VPN IPsec site à site** : même annuaire et mêmes partages partout |
| Droits gérés à la main | Modèle **AGDLP** appliqué à une matrice des droits, **droits NTFS** |
| Les RH veulent créer les comptes seules | **Délégation** sur l'unité d'organisation + **script PowerShell** |
| Aucune politique de mots de passe | Politique alignée sur les recommandations de l'**ANSSI** |
| Clés USB, postes non verrouillés | **GPO** : verrouillage de session, blocage du stockage amovible, restrictions |
| Sauvegardes manuelles | Sauvegardes automatiques **3-2-1** |
| Salariés peu sensibilisés | **Guide de sensibilisation** à la cybersécurité |

![Architecture cible](diagrams/L1_Target_Architecture.png)

## Les scripts PowerShell

**[`New-GreenResoEmployee.ps1`](scripts/New-GreenResoEmployee.ps1)** – lancé par les RH pour créer le compte d'un nouveau salarié :
- construit l'identifiant sans accents ni espaces, et ajoute un numéro s'il existe déjà ;
- crée le compte dans l'unité d'organisation du service et l'ajoute au groupe global (AGDLP) ;
- demande le mot de passe temporaire de façon sécurisée et force son changement à la première connexion ;
- en cas d'erreur, supprime le compte à moitié créé pour ne laisser aucun compte « fantôme ».

**[`New-GreenResoFileShares.ps1`](scripts/New-GreenResoFileShares.ps1)** – crée l'arborescence des dossiers partagés :
- applique les droits NTFS de la matrice (groupes de domaine local en modification ou en lecture) et coupe l'héritage ;
- publie les partages SMB avec l'énumération basée sur l'accès : chacun ne voit que les dossiers qu'il peut ouvrir ;
- crée l'espace personnel caché `Users$`, où chaque salarié ne voit et ne possède que son propre dossier.

## Les livrables

| Document | Contenu |
|---|---|
| [Rapport technique](docs/Project_GreenReso_Technical_Report.pdf) | Infrastructure cible, plan d'adressage, règles de flux, AD, AGDLP, GPO, sauvegardes, maquette |
| [Schéma d'infrastructure](docs/Project_GreenReso_Deliverable1_Infrastructure_Diagram.pdf) | Architecture logique cible et choix de conception |
| [Guide de sensibilisation](docs/GreenReso_Cybersecurity_Awareness_Guide.pdf) | Les bons réflexes au quotidien, pour des salariés sans connaissances techniques |
| [Schémas](diagrams/) | Architecture cible (fichier draw.io modifiable) et maquette de laboratoire |

## La maquette

Montée sur VMware Workstation, pour tester la création des comptes, les droits et les GPO :
- **SRV-DC** : Windows Server 2022, contrôleur de domaine (AD DS, DNS, DHCP), serveur de fichiers, GPO et scripts ;
- **WS-SAL-01** : poste client Windows 11, joint au domaine `greenreso.local` ;
- **SRV-BCK** : Ubuntu Server 24.04, cible des sauvegardes (Samba).

Simplifications du labo : un seul sous-réseau au lieu des 9 VLAN, un seul poste client pour tous les services, et pas de sites distants ni de VPN.

![Maquette de laboratoire](diagrams/L1_Lab_Mockup.png)

## Équipe

Muchun Liu, Christian Fung Castrillo et **Mohamed Laaraj** ([@LAARAJM](https://github.com/LAARAJM)).

---

## English summary

Team project (3 students) from the **Networks, Information Systems and Security** block, CESI Strasbourg, November 2026. We designed and secured the information system of a 40-employee, 3-site SME: Active Directory domain, one VLAN per department, site-to-site IPsec VPN, AGDLP rights model with NTFS permissions, ANSSI-aligned password policy, GPOs (screen lock, removable storage blocked), 3-2-1 backups and a staff awareness guide. The two PowerShell scripts automate HR account creation (with rollback on failure) and the shared folder tree with its NTFS rights and SMB shares.
