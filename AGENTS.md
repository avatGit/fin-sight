# AGENTS.md — Assistant Financier Intelligent (Afrique)

Ce fichier guide tout agent IA (Gemini, Claude Code, Cursor, etc.) travaillant sur ce projet.
Lis-le entièrement avant d'écrire la moindre ligne de code.

---

## 🎯 Vision du projet

Une application mobile Flutter qui aide les utilisateurs du Burkina Faso à mieux gérer
leurs finances personnelles Mobile Money. Elle lit automatiquement les SMS Orange Money
et Moov Money, classe les transactions, simule des décisions financières, et propose
un assistant IA conversationnel.

**Utilisateur cible :** Jeune adulte urbain au Burkina Faso, utilisant Orange Money
et/ou Moov Money au quotidien, connecté de façon intermittente.

**Périmètre explicite :** L'app suit UNIQUEMENT les transactions Mobile Money (Orange et Moov).
Les transactions en liquide ne sont pas capturées. Ce périmètre doit être communiqué
clairement à l'utilisateur (onboarding + mention discrète sur le Dashboard).

**Principe fondateur : Offline-first.** L'app doit fonctionner sans connexion internet.
L'IA conversationnelle est une couche bonus débloquée uniquement quand le réseau est disponible.

---

## 🗂️ Architecture des dossiers

```
lib/
├── main.dart
├── app/
│   ├── app.dart                  # MaterialApp + thème global
│   └── routes.dart               # Toutes les routes nommées
├── core/
│   ├── constants/
│   │   ├── app_colors.dart       # Palette officielle (NE PAS modifier ailleurs)
│   │   ├── app_typography.dart   # Styles de texte officiels
│   │   └── app_spacing.dart      # Espacements standardisés
│   ├── models/
│   │   ├── transaction.dart      # Modèle Hive principal
│   │   ├── category.dart
│   │   ├── goal.dart
│   │   ├── wallet_balance.dart   # Soldes connus par opérateur (dont Coffre Fort)
│   │   └── contact.dart          # Personnes, marchands, agents extraits des SMS
│   ├── services/
│   │   ├── hive_service.dart     # Init et accès Hive
│   │   ├── sms_parser_service.dart
│   │   ├── contact_service.dart  # Gestion contacts : création, dédup, fusion
│   │   ├── export_service.dart   # Export CSV des transactions
│   │   └── ai_service.dart       # Appels API Claude (online uniquement)
│   └── utils/
│       ├── formatters.dart       # Formatage FCFA, dates
│       └── connectivity.dart     # Vérification réseau
├── features/
│   ├── onboarding/
│   │   └── onboarding_screen.dart
│   ├── dashboard/
│   │   ├── dashboard_screen.dart
│   │   └── widgets/
│   ├── transactions/
│   │   ├── transactions_screen.dart
│   │   ├── add_transaction_screen.dart
│   │   └── widgets/
│   ├── contacts/
│   │   ├── contacts_screen.dart        # Liste contacts/marchands/agents
│   │   ├── contact_detail_screen.dart  # Profil + historique + solde net
│   │   └── widgets/
│   ├── simulator/
│   │   ├── simulator_screen.dart
│   │   └── widgets/
│   ├── assistant/
│   │   ├── assistant_screen.dart
│   │   └── widgets/
│   └── settings/
│       └── settings_screen.dart        # Numéro téléphone, seuils alertes, export
└── shared/
    └── widgets/
        ├── app_button.dart
        ├── app_card.dart
        └── bottom_nav.dart
```

---

## 📦 Stack technique

### Dépendances principales (`pubspec.yaml`)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # Stockage local
  hive: ^2.2.3
  hive_flutter: ^1.1.0

  # State management
  flutter_riverpod: ^2.5.1

  # Graphiques
  fl_chart: ^0.68.0

  # SMS (PAS telephony qui est abandonné)
  flutter_sms_inbox: ^1.0.3

  # Notifications locales
  flutter_local_notifications: ^17.0.0

  # Réseau (pour l'IA)
  http: ^1.2.1
  connectivity_plus: ^6.0.3

  # Export CSV
  csv: ^6.0.0

  # Partage de fichiers (pour l'export)
  share_plus: ^9.0.0

  # UI utilitaires
  google_fonts: ^6.2.1
  flutter_animate: ^4.5.0
  intl: ^0.19.0

dev_dependencies:
  hive_generator: ^2.0.1
  build_runner: ^2.4.9
```

---

## 🎨 Charte design — OBLIGATOIRE

Le design est une priorité absolue. Cette app doit avoir une identité visuelle forte,
africaine et moderne — pas un template Material Design générique.

### Palette de couleurs

```dart
// lib/core/constants/app_colors.dart
class AppColors {
  // Primaires
  static const primary       = Color(0xFF1B7A4A); // Vert forêt profond
  static const primaryLight  = Color(0xFF2EA86A); // Vert émeraude
  static const primaryDark   = Color(0xFF0F4D2E); // Vert nuit

  // Accents
  static const accent        = Color(0xFFE8A020); // Or soleil — signature de l'app
  static const accentLight   = Color(0xFFF5C842);

  // Opérateurs — badges visuels
  static const orangeMoney   = Color(0xFFFF6600); // Orange vif
  static const moovMoney     = Color(0xFF0066CC); // Bleu Moov

  // Neutres
  static const background    = Color(0xFF0D1117);
  static const surface       = Color(0xFF161B22);
  static const surfaceLight  = Color(0xFF21262D);

  // Texte
  static const textPrimary   = Color(0xFFE6EDF3);
  static const textSecondary = Color(0xFF8B949E);
  static const textMuted     = Color(0xFF484F58);

  // Sémantiques
  static const success       = Color(0xFF2EA86A);
  static const danger        = Color(0xFFE05252);
  static const warning       = Color(0xFFE8A020);
  static const info          = Color(0xFF58A6FF);
}
```

### Typographie

```dart
// lib/core/constants/app_typography.dart
// Police principale : "Plus Jakarta Sans" (Google Fonts)
// Police chiffres/données : "JetBrains Mono" (monospace lisible)

class AppTypography {
  static final displayLarge = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 32, fontWeight: FontWeight.w800,
    color: AppColors.textPrimary, letterSpacing: -0.5,
  );
  static final headingMedium = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 20, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static final bodyRegular = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 14, fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static final amountLarge = TextStyle(
    fontFamily: 'JetBrains Mono',
    fontSize: 28, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static final amountSmall = TextStyle(
    fontFamily: 'JetBrains Mono',
    fontSize: 16, fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
}
```

### Espacements

```dart
// lib/core/constants/app_spacing.dart
class AppSpacing {
  static const xs  = 4.0;
  static const sm  = 8.0;
  static const md  = 16.0;
  static const lg  = 24.0;
  static const xl  = 32.0;
  static const xxl = 48.0;
}
```

### Règles de design à respecter impérativement

1. **Fond sombre uniquement** — pas de mode clair pour le MVP
2. **Border radius : 16px** pour les cartes, 12px pour les boutons, 8px pour les chips/badges
3. **L'accent doré (`#E8A020`) est réservé** aux montants importants, CTA principal, score
4. **Ombres** : utiliser `BoxShadow` avec `color: Colors.black45` uniquement
5. **Animations** : utiliser `flutter_animate` pour les entrées d'écran (fadeIn + slideY, 300ms)
6. **Pas d'AppBar classique** — utiliser des headers custom intégrés dans le scroll
7. **Chiffres financiers** toujours en `JetBrains Mono`
8. **Formatage FCFA** : `150 000 FCFA` (espace comme séparateur de milliers, jamais de virgule)
9. **Badges opérateur** : petit chip coloré sur chaque card de transaction
   - Orange Money → fond `AppColors.orangeMoney` (#FF6600), texte blanc, label "Orange"
   - Moov Money  → fond `AppColors.moovMoney` (#0066CC), texte blanc, label "Moov"
   - Manuel      → fond `AppColors.surfaceLight`, texte `textSecondary`, label "Manuel"

---

## 🗃️ Modèles de données Hive

```dart
// lib/core/models/transaction.dart
@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)  String id;              // UUID
  @HiveField(1)  int amount;             // Montant total prélevé en centimes (frais inclus)
  @HiveField(2)  String type;            // 'income' | 'expense' | 'internal_transfer'
  @HiveField(3)  String categoryId;
  @HiveField(4)  DateTime date;
  @HiveField(5)  String description;
  @HiveField(6)  String source;          // 'manual' | 'sms'
  @HiveField(7)  String? rawSms;
  @HiveField(8)  String operator;        // 'orange' | 'moov' | 'manual'
  @HiveField(9)  int fees;               // Frais en centimes (inclus dans amount)
  @HiveField(10) int? balanceAfter;      // Solde après transaction en centimes
  @HiveField(11) String? transactionId;  // ID/référence opérateur (Trans ID, TID)
  @HiveField(12) String? contactId;      // Référence vers Contact (si applicable)
}

// IMPORTANT : amount = total prélevé (frais inclus). Ne jamais utiliser double.

// lib/core/models/category.dart
@HiveType(typeId: 1)
class Category extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;
  @HiveField(2) String icon;    // emoji
  @HiveField(3) String color;   // hex string
}

// lib/core/models/goal.dart
@HiveType(typeId: 2)
class Goal extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;
  @HiveField(2) int targetAmount;   // en centimes
  @HiveField(3) int savedAmount;    // en centimes
  @HiveField(4) DateTime deadline;
  @HiveField(5) bool isCompleted;
}

// lib/core/models/wallet_balance.dart
@HiveType(typeId: 3)
class WalletBalance extends HiveObject {
  @HiveField(0) String operator;        // 'orange' | 'moov'
  @HiveField(1) int normalBalance;      // Solde principal en centimes
  @HiveField(2) int? coffreBalance;     // Solde Coffre Fort Orange (null si inconnu)
  @HiveField(3) DateTime lastUpdated;
}

// Règle affichage Dashboard (solde Orange) :
// - Toujours afficher normalBalance
// - Si coffreBalance != null && coffreBalance > 0 :
//     afficher "Solde principal : X FCFA" + "Coffre Fort : Y FCFA" + total combiné
// - Si coffreBalance == null ou == 0 : afficher uniquement normalBalance

// lib/core/models/contact.dart
@HiveType(typeId: 4)
class Contact extends HiveObject {
  @HiveField(0) String id;                    // UUID
  @HiveField(1) String name;                  // Nom affiché (normalisé Title Case)
  @HiveField(2) List<String> knownNumbers;    // Numéros connus, normalisés à 8 chiffres
  @HiveField(3) String contactType;           // 'person' | 'merchant' | 'agent'
  @HiveField(4) String operator;              // 'orange' | 'moov' | 'both' | 'unknown'
  @HiveField(5) String? note;                 // Note libre de l'utilisateur
  @HiveField(6) DateTime firstSeen;           // Date de la première transaction
  @HiveField(7) DateTime lastSeen;            // Date de la dernière transaction
  @HiveField(8) bool isArchived;              // Contact archivé par l'utilisateur
}

// Règles de normalisation des numéros (contact_service.dart) :
// - Supprimer l'indicatif pays : "22670123456" → "70123456"
// - Conserver 8 chiffres burkinabè
// - Matching : si un numéro normalisé existe déjà dans knownNumbers d'un Contact,
//   c'est le même contact — mettre à jour lastSeen, ne pas créer de doublon
// - Fusion manuelle : l'utilisateur peut fusionner deux contacts depuis l'UI
```

### Catégories par défaut

```dart
// Initialiser dans HiveService.init() si la box categories est vide
const defaultCategories = [
  Category(id: 'food',       name: 'Nourriture',       icon: '🍲', color: '#E8A020'),
  Category(id: 'transport',  name: 'Transport',         icon: '🛵', color: '#58A6FF'),
  Category(id: 'health',     name: 'Santé',             icon: '💊', color: '#E05252'),
  Category(id: 'housing',    name: 'Logement',          icon: '🏠', color: '#2EA86A'),
  Category(id: 'telecom',    name: 'Télécoms',          icon: '📱', color: '#8B949E'),
  Category(id: 'electricity',name: 'Électricité',       icon: '⚡', color: '#F5C842'),
  Category(id: 'water',      name: 'Eau',               icon: '💧', color: '#58A6FF'),
  Category(id: 'entertain',  name: 'Divertissement',    icon: '🎉', color: '#FF6600'),
  Category(id: 'saving',     name: 'Épargne',           icon: '🏦', color: '#2EA86A'),
  Category(id: 'general',    name: 'Général',           icon: '📦', color: '#484F58'),
  Category(id: 'internal',   name: 'Transfert interne', icon: '🔄', color: '#484F58'),
];
```

---

## 👤 Contacts — Personnes, Marchands, Agents

### Principe général

Les contacts sont extraits automatiquement des SMS parsés. Trois types distincts :
- **person** : individu physique (envoi/réception compte à compte, transfert avec code)
- **merchant** : commerce ou service (paiement marchand, SONABEL, ONEA, CANAL+)
- **agent** : point de service Mobile Money (retrait, dépôt)

### contact_service.dart — logique clé

```dart
// Déterminer le type depuis le type de transaction SMS
String inferContactType(String smsType) {
  switch (smsType) {
    case 'send': case 'receive': case 'transfer_code': return 'person';
    case 'merchant_payment': case 'bill_payment':      return 'merchant';
    case 'withdrawal': case 'deposit':                 return 'agent';
    default: return 'person';
  }
}

// Normaliser un numéro burkinabè vers 8 chiffres
String normalizePhone(String raw) {
  String digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('226') && digits.length == 11) {
    return digits.substring(3); // "22670123456" → "70123456"
  }
  if (digits.length == 8) return digits;
  return digits; // retourner tel quel si format inconnu
}

// Chercher un contact existant par numéro, créer si absent
Future<Contact> findOrCreateContact({
  required String name,
  required String rawNumber,
  required String contactType,
  required String operator,
}) async {
  final normalized = normalizePhone(rawNumber);
  // Chercher dans la box contacts si un contact a ce numéro dans knownNumbers
  final existing = contactsBox.values.firstWhereOrNull(
    (c) => c.knownNumbers.contains(normalized),
  );
  if (existing != null) {
    existing.lastSeen = DateTime.now();
    // Ajouter l'opérateur si nouveau
    if (existing.operator != operator && existing.operator != 'both') {
      existing.operator = 'both';
    }
    await existing.save();
    return existing;
  }
  // Créer un nouveau contact
  final contact = Contact(
    id: const Uuid().v4(),
    name: toTitleCase(name),   // "DJENEBA DIABATE" → "Djeneba Diabate"
    knownNumbers: [normalized],
    contactType: contactType,
    operator: operator,
    note: null,
    firstSeen: DateTime.now(),
    lastSeen: DateTime.now(),
    isArchived: false,
  );
  await contactsBox.put(contact.id, contact);
  return contact;
}
```

### contact_detail_screen.dart — contenu

- Nom du contact + type (badge person/merchant/agent)
- Note personnelle (champ éditable, sauvegardé dans `contact.note`)
- **Solde net** entre l'utilisateur et ce contact :
  `solde_net = total_reçu_de_ce_contact - total_envoyé_à_ce_contact`
  Affichage : positif → "Il/Elle te doit X FCFA" (vert), négatif → "Tu lui dois X FCFA" (rouge),
  zéro → "Vous êtes à l'équilibre" (neutre)
  Bouton "Marquer comme soldé" → remet le compteur à zéro (ne supprime pas les transactions)
- Historique des transactions avec ce contact (liste chronologique)
- Raccourci "Nouvelle transaction" → ouvre add_transaction_screen.dart pré-rempli
  avec ce contact

### contacts_screen.dart — organisation

Trois onglets : **Personnes** | **Marchands** | **Agents**
- Tri par défaut : dernière transaction (plus récent en premier)
- Recherche par nom ou numéro
- Swipe pour archiver un contact (le masque de la liste principale)

---

## 🔔 Alertes de solde bas

Déclenchées localement (offline-first), sans serveur.

### Logique

Après chaque SMS parsé avec succès, vérifier le `balanceAfter` extrait :
```dart
// dans sms_parser_service.dart, après mise à jour de WalletBalance
void checkBalanceAlert(String operator, int newBalance) {
  final threshold = settingsBox.get('alert_threshold_$operator') ?? 100000; // 1000 FCFA défaut
  if (newBalance < threshold) {
    _sendLocalNotification(
      title: 'Solde bas — ${operator == 'orange' ? 'Orange Money' : 'Moov Money'}',
      body: 'Ton solde est de ${formatCents(newBalance)}. Pense à recharger.',
    );
  }
}
```

### Paramétrage (settings_screen.dart)

- Seuil d'alerte Orange Money : slider ou champ texte, défaut 1 000 FCFA
- Seuil d'alerte Moov Money : idem, défaut 1 000 FCFA
- Les seuils sont stockés dans une `Box<int>` Hive avec clés
  `'alert_threshold_orange'` et `'alert_threshold_moov'` (en centimes)
- Option pour désactiver les alertes par opérateur

---

## 📈 Historique des soldes dans le temps

Graphique d'évolution du solde sur 30 jours, construit à partir des `balanceAfter`
déjà extraits des SMS — aucune donnée supplémentaire à collecter.

### Logique de construction

```dart
// Construire la série de points pour fl_chart
List<FlSpot> buildBalanceHistory(String operator, List<Transaction> transactions) {
  // Filtrer les transactions de cet opérateur avec balanceAfter connu
  final relevant = transactions
      .where((t) => t.operator == operator && t.balanceAfter != null)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  // Garder uniquement le dernier balanceAfter de chaque journée
  final Map<int, int> dayToBalance = {};
  for (final t in relevant) {
    final dayKey = DateTime(t.date.year, t.date.month, t.date.day)
        .millisecondsSinceEpoch;
    dayToBalance[dayKey] = t.balanceAfter!; // écrase → garde le dernier de la journée
  }

  return dayToBalance.entries
      .map((e) => FlSpot(e.key.toDouble(), e.value / 100)) // centimes → FCFA
      .toList()
    ..sort((a, b) => a.x.compareTo(b.x));
}
```

### Affichage

- Sur le Dashboard, sous les totaux revenus/dépenses
- Graphique linéaire `fl_chart` avec une courbe par opérateur actif
  (Orange en `AppColors.orangeMoney`, Moov en `AppColors.moovMoney`)
- Si un seul opérateur est utilisé : une seule courbe
- Axe X : dates (format "12 Juil"), axe Y : montants FCFA
- Si moins de 2 points pour un opérateur : ne pas afficher la courbe,
  afficher "Pas encore assez de données pour afficher l'historique"

---

## 📤 Export CSV

### export_service.dart

```dart
class ExportService {
  // Générer un CSV de toutes les transactions (ou filtrées par opérateur)
  static Future<File> exportTransactionsCsv({
    required List<Transaction> transactions,
    required Map<String, Category> categories,
    required Map<String, Contact> contacts,
  }) async {
    final rows = <List<dynamic>>[
      // En-tête
      ['Date', 'Type', 'Montant (FCFA)', 'Frais (FCFA)', 'Catégorie',
       'Description', 'Contact', 'Opérateur', 'Solde après', 'ID Transaction'],
    ];

    for (final t in transactions) {
      rows.add([
        DateFormat('dd/MM/yyyy HH:mm').format(t.date),
        t.type == 'income' ? 'Revenu' : t.type == 'expense' ? 'Dépense' : 'Transfert interne',
        (t.amount / 100).toStringAsFixed(0),
        (t.fees / 100).toStringAsFixed(0),
        categories[t.categoryId]?.name ?? '',
        t.description,
        contacts[t.contactId ?? '']?.name ?? '',
        t.operator == 'orange' ? 'Orange Money' : t.operator == 'moov' ? 'Moov Money' : 'Manuel',
        t.balanceAfter != null ? (t.balanceAfter! / 100).toStringAsFixed(0) : '',
        t.transactionId ?? '',
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final directory = await getTemporaryDirectory();
    final fileName = 'finsight_export_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(csv, encoding: utf8);
    return file;
  }
}
```

### Déclenchement (settings_screen.dart)

Bouton "Exporter mes transactions" → génère le CSV → ouvre le sélecteur de partage
natif Android via `share_plus` (WhatsApp, email, Google Drive, etc.).
Permettre de filtrer : toutes les transactions / 30 derniers jours / par opérateur.

---

## 📲 Parsing SMS — Orange Money & Moov Money

### Règles générales de parsing

1. **Détection de l'opérateur** : via l'adresse expéditeur du SMS
   - Orange Money : expéditeur contient `"Orange Money"`, `"Orange"`, ou numéro court Orange
   - Moov Money : expéditeur contient `"MOOV"`, `"Moov Money"`, `"Moov Africa"`
2. **Jamais enregistrer silencieusement** : toujours afficher une card de confirmation
   à l'utilisateur avant d'enregistrer, avec possibilité de modifier la catégorie
3. **SMS non reconnu** : logger le SMS brut + notifier l'utilisateur (badge paramètres)
4. **Formats de montants** :
   - Orange : `500.00` ou `1,500.00` (point décimal, virgule pour milliers)
   - Moov : `1 250,00` (virgule décimale, espace pour milliers)
   - Parser avec `parseAmountToCents(String raw, String operator) → int`
5. **On enregistre toujours le TOTAL prélevé** (montant + frais) comme `amount`
6. **balanceAfter** : extraire et stocker pour mettre à jour `WalletBalance`
   ET construire l'historique des soldes ET déclencher les alertes de solde bas
7. **Après parsing réussi** : appeler `findOrCreateContact()` si le SMS contient
   un nom/numéro de personne, marchand ou agent

### Fonction utilitaire de parsing des montants

```dart
// lib/core/utils/formatters.dart

int parseAmountToCents(String raw, String operator) {
  String cleaned = raw.trim();
  if (operator == 'orange') {
    cleaned = cleaned.replaceAll(',', '');
    cleaned = cleaned.replaceAll(' FCFA', '').trim();
    return (double.parse(cleaned) * 100).round();
  } else {
    // Moov : "1 250,00"
    cleaned = cleaned.replaceAll(' ', '');
    cleaned = cleaned.replaceAll(',', '.');
    cleaned = cleaned.replaceAll('FCFA', '').trim();
    return (double.parse(cleaned) * 100).round();
  }
}

String formatCents(int cents) {
  final fcfa = cents ~/ 100;
  final formatted = fcfa.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]} ',
  );
  return '$formatted FCFA';
}
```

---

### Formats SMS Orange Money

**Expéditeur SMS :** `"Orange Money BF"` ou `"Orange Money"`

#### 1. Envoi d'argent (compte à compte)
```
Pattern clé : "vous avez transfere [MONTANT] FCFA au numero"
Type : expense | Catégorie auto : general
Contact : findOrCreateContact(name, numero, 'person', 'orange')
Exemple :
'Cher client, vous avez transfere 202.00 FCFA au numero 67833586,AUBIN ARNAUD RELWENDE.
Votre solde est de 3648.375 FCFA. ID Trans: PP260611.2118.68188342. ...'
```

#### 2. Réception d'argent (compte à compte)
```
Pattern clé : "Vous avez recu [MONTANT] FCFA du [NUMERO],[NOM]"
ou avec frais/taxes : "Vous avez recu [MONTANT] FCFA, Frais: [FRAIS] FCFA, Taxe: [TAXE] FCFA du [NUMERO],[NOM]"
Type : income | Catégorie auto : general
Contact : findOrCreateContact(name, numero, 'person', 'orange')
Exemples :
- 'Vous avez recu 500.00 FCFA du 05141257,AbdoulAziz.
Le solde de votre compte est de 4987.875 FCFA Trans ID: PP260611.1904.86741381. ...'
- 'Vous avez recu 101.0 FCFA, Frais:  FCFA, Taxe:  FCFA du 06265730,ONVIEN JAMAL STEVE. Le solde de votre compte est de 9167.524 FCFA Trans ID: PP260715.1543.71358434. Flashez le QR CODE marchand...'
```

#### 3. Dépôt par agent
```
Pattern clé : "Cher client, vous avez recu [MONTANT] FCFA de [CODE_AGENT] [NOM_AGENT]"
Distinction : commence par "Cher client" + expéditeur est un code numérique (7 chiffres)
Type : income | Catégorie auto : general
Contact : findOrCreateContact(nom_agent, code_agent, 'agent', 'orange')
Exemple :
'Cher client, vous avez recu 15,000.00 FCFA de 8034799 OUEDRAOGO.
Votre solde est de 19853.443 FCFA. ID Trans: CI260511.1754.94949550. ...'
```

#### 4. Retrait
```
Pattern clé : "Vous avez retire [MONTANT] FCFA aupres de l agent"
Type : expense | Catégorie auto : general
Contact : findOrCreateContact(nom_agent, code_agent, 'agent', 'orange')
Exemple :
'Vous avez retire 500.00 FCFA aupres de l agent 1744842 ANSV SAWADOGO MORE C2EGF,
Trans ID : CO260605.2005.60705657. Votre solde est de : 4751.675 FCFA. ...'
```

#### 5. Paiement marchand
```
Pattern clé : "Votre paiement de [MONTANT] FCFA a [MARCHAND] a ete effectue avec succes"
ou avec frais/taxes : "Votre paiement de [MONTANT] FCFA, Frais: [FRAIS] FCFA, Taxe: [TAXE] FCFA a [MARCHAND] a ete effectue avec succes"
Type : expense
Catégorie auto :
  - MARCHAND contient "SONABEL" → electricity
  - MARCHAND contient "ONEA"    → water
  - MARCHAND contient "INTOUCH" ou "CANAL" → entertain
  - Sinon → general
Contact : findOrCreateContact(nom_marchand, '', 'merchant', 'orange')
Exemples :
- 'Votre paiement de 300.00 FCFA a DJENEBA DIABATE a ete effectue avec succes.
Votre solde est de : 3345.375 FCFA. Trans id: MP260612.1117.95760059.'
- 'Votre paiement de 400.00 FCFA, Frais: 3.4783 FCFA, Taxe: 0.5217 FCFA a ACCEPTEUR GD LA NOUVELLE LAITERIE GADEYA FASO LA NOUVELLE LAITERIE GADEYA FASO a ete effectue avec succes. Votre solde est de : 9066.524 FCFA. Trans id: MP260715.1011.60753575.'
- 'Votre paiement de 900.00 FCFA a harouna kobre a ete effectue avec succes. Votre solde est de : 14989.524 FCFA. Trans id: MP260712.2013.45382333.'
```

#### 6. Achat d'unités téléphoniques
```
Pattern clé : "Vous avez recharge [MONTANT] FCFA d unites"
Type : expense | Catégorie auto : telecom
Description : "Achat unités Orange" | Pas de contact
Exemple :
'Vous avez recharge 150.00 FCFA d unites. ... Votre solde est de 3850.375 FCFA.
TRANS ID: RC260611.2047.19339798. ...'
```

#### 7. Achat forfait internet / mégas
```
Patterns clés (plusieurs variantes) :
  - "Votre paiement de [MONTANT] FCFA a Forfait Internet"
  - "Votre souscription au forfait internet [X]Go"
  - "Votre souscription à l'offre [PROMO]" + mention Mo/Go
Type : expense | Catégorie auto : telecom
Description : "Forfait internet Orange" | Pas de contact
```

#### 8. Transfert vers Coffre Fort
```
Pattern clé : "Vous avez transfere [MONTANT] FCFA vers votre Coffre Fort"
Type : internal_transfer | Catégorie auto : internal | Pas de contact
→ Mettre à jour WalletBalance.coffreBalance (Solde Coffre Fort extrait)
→ Mettre à jour WalletBalance.normalBalance (Solde Normal extrait)
Exemple :
'Vous avez transfere 129.00 FCFA vers votre Coffre Fort.
Solde Coffre Fort : 429.0 FCFA. Solde Normal:4000.375 FCFA.
ID Tran: IR260611.2013.25789810.'
```

#### 9. Retrait du Coffre Fort
```
Pattern clé : "Vous avez débloqué [MONTANT] FCFA de votre compte O'coffre"
Type : internal_transfer | Catégorie auto : internal | Pas de contact
→ Mettre à jour WalletBalance.coffreBalance et normalBalance
```

#### 10. Transfert avec code (non-abonné)
```
Expéditeur — Pattern : "Votre transfert de [MONTANT] FCFA au numéro ... Le code de retrait est"
Type : expense | Contact : person

Bénéficiaire — Pattern : "Vous avez reçu un transfert de [MONTANT] FCFA ... Pour retirer votre argent"
Type : income | Contact : person
```

#### 11. Transfert international reçu
```
Pattern clé : "Transfert d argent de [MONTANT] FCFA recu du +[INDICATIF]"
Type : income | Catégorie auto : general
Contact : findOrCreateContact(numéro_avec_indicatif, numéro, 'person', 'orange')
Exemple :
'Transfert d argent de 4078 FCFA recu du +18734555260 (Canada).
Nouveau solde OM : 6445.675 FCFA. ID : ad36a8e8. Orange Money vous remercie.'
```

#### 12. Paiement factures SONABEL (Électricité Cash Power)
```
Pattern clé : Contient "SONABEL", "Abonne :", "No.Compteur:", "CODE:" et "Cout energie:"
Type : expense | Catégorie auto : electricity
Montant : Somme de Cout energie + Tsdaae + Tde + TVA (converti en centimes)
Frais : Extrait depuis "Frais:"
Description : "Achat Électricité SONABEL (Code: [CODE])"
Exemple :
'SONABEL
Abonne : DB 0008 0005 0004
Nom : BAKALA A IGNACE
No.Compteur: 37234112060
 Tsdaae: 228.90 FCFA 
 Tde: 146.20 FCFA 
TVA : 0.0F
Cout energie: 5624.9F
Energie payee: 73.1 Kwh
--------------------
CODE: 5535 1484 8916 9559 3075
--------------------
Frais: 150.0 FCFA
TXN ID : MP260708.1551.60778219'
```

---

### Formats SMS Moov Money

**Expéditeur SMS :** `"MOOV Money"` ou `"Moov Africa"`
**Format montants :** virgule décimale, espace milliers → `parseAmountToCents(raw, 'moov')`
**Règle frais :** enregistrer le champ `Total` comme `amount`, `Frais` dans `fees`

#### 1. Envoi d'argent
```
Pattern clé : "Transfert National reussi pour [NOM]" + ligne "Total:"
Type : expense | amount = Total | fees = Frais
Contact : findOrCreateContact(nom, numero_mobile, 'person', 'moov')
Exemple :
'Transfert National reussi pour DJENEBA DIABATE.
Numéro de mobile: 22671882939 | Montant: 400,00 FCFA | Frais: 0,00 FCFA
Total: 400,00 FCFA | Date: 07/01/2026 13:48:47 | TID: DA704TP78M | Solde: 558,00 FCFA'
```

#### 2. Réception d'argent
```
Pattern clé : "Vous avez reçu [MONTANT] FCFA de [NOM]" (SMS Moov)
Type : income
Contact : findOrCreateContact(nom, numero, 'person', 'moov')
Exemple :
'Vous avez reçu 2 000,00 FCFA de Wahab Kabore.
Numéro: 22602026549 | Date: 30/12/2025 08:27:00 | TID: CLU84D8WNI | Solde: 2 008,00 FCFA'
```

#### 3. Retrait
```
Pattern clé : "Retrait d'argent réussi auprès de l'Agent [NOM]" + ligne "Total:"
Type : expense | amount = Total | fees = Frais
Contact : findOrCreateContact(nom_agent, code_agent, 'agent', 'moov')
```

#### 4. Dépôt par agent
```
Pattern clé : "Depot d'argent reussi aupres de: [NOM_AGENT]"
Type : income | amount = Montant (pas de Total ici)
Contact : findOrCreateContact(nom_agent, code_agent, 'agent', 'moov')
```

#### 5. Paiement marchand
```
Pattern clé : "Paiement reussi aupres du marchand [NOM]" + ligne "Total:"
Type : expense | amount = Total | fees = Frais
Catégorie auto :
  - NOM contient "PHARMACIE" ou "CLINIQUE" ou "HOPITAL" → health
  - NOM contient "SONABEL" → electricity
  - NOM contient "ONEA"    → water
  - Sinon → general
Contact : findOrCreateContact(nom, code_marchand, 'merchant', 'moov')
```

#### 6. Paiement SONABEL
```
Pattern clé : "SONABEL Recharge reussie"
Type : expense | Catégorie auto : electricity
amount = Montant (frais = 0) | Pas de contact
```

#### 7. Paiement ONEA
```
Pattern clé : "Paiement réussi pour la facture ONEA"
Type : expense | Catégorie auto : water
amount = "Montant total" (pénalité incluse) | fees = Frais | Pas de contact
```

#### 8. Achat d'unités Moov (cas spécial)
```
Pattern clé : "Vous avez recu [MONTANT] FCFA de credit du [NUMERO] via MOOV Money"

Si NUMERO normalisé == numéro utilisateur (enregistré en onboarding) :
  → Type : expense | Catégorie : telecom | Description : "Achat unités Moov"
Si NUMERO != numéro utilisateur :
  → Type : income | Catégorie : telecom | Description : "Crédit reçu Moov"
Si numéro utilisateur non renseigné :
  → SMS non reconnu + notification rappel paramètres
```

---

## 👤 Onboarding

Au premier lancement :

1. **Écran de bienvenue** :
   > "FinSight suit automatiquement tes transactions Orange Money et Moov Money.
   > Les paiements en liquide ne sont pas inclus."

2. **Saisie du numéro de téléphone** (optionnel, fortement recommandé) :
   > "Pour détecter tous tes achats d'unités Moov Money, entre ton numéro."
   - Format burkinabè : 8 chiffres (70XXXXXX, 65XXXXXX, etc.)
   - Stocké dans `Box<String>` Hive, clé `'userPhone'`
   - Si passé : rappel visible dans settings_screen.dart

3. **Sélection des opérateurs utilisés** :
   - Orange Money ☑  Moov Money ☑ (les deux par défaut)
   - Stocké dans `Box<bool>` Hive, clés `'useOrange'` et `'useMoov'`

---

## 📊 Filtres par opérateur

Sélecteur à 4 positions sur Transactions ET Dashboard :
```
[ Tout ] [ Orange ] [ Moov ] [ Manuel ]
```
Totaux recalculés dynamiquement selon le filtre.
**Score de santé financière** : toujours calculé sur "Tout", jamais filtré.

---

## 🤖 Intégration IA (Claude API)

```dart
class AiService {
  static const _apiUrl = 'https://api.anthropic.com/v1/messages';
  static const _model  = 'claude-sonnet-4-6';

  static String buildFinancialContext(List<Transaction> transactions) {
    final totalIncome   = transactions.where((t) => t.type == 'income')
        .fold(0, (sum, t) => sum + t.amount);
    final totalExpense  = transactions.where((t) => t.type == 'expense')
        .fold(0, (sum, t) => sum + t.amount);
    final orangeCount   = transactions.where((t) => t.operator == 'orange').length;
    final moovCount     = transactions.where((t) => t.operator == 'moov').length;
    return '''
Contexte financier de l'utilisateur (30 derniers jours) :
- Revenus totaux : ${formatCents(totalIncome)}
- Dépenses totales : ${formatCents(totalExpense)}
- Solde estimé : ${formatCents(totalIncome - totalExpense)}
- Transactions Orange Money : $orangeCount
- Transactions Moov Money : $moovCount
- Nombre total : ${transactions.length}
''';
  }

  static Future<String> chat(String userMessage, String financialContext) async {
    final response = await http.post(Uri.parse(_apiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': _model,
        'max_tokens': 1000,
        'system': '''Tu es un assistant financier personnel pour un utilisateur au Burkina Faso.
Tu réponds en français, de façon claire et concise.
Tu utilises toujours le FCFA comme devise.
Tu es bienveillant, pratique, et tu évites le jargon financier complexe.
Tu sais que l'utilisateur utilise Orange Money et/ou Moov Money.
$financialContext''',
        'messages': [{'role': 'user', 'content': userMessage}],
      }),
    );
    final data = jsonDecode(response.body);
    return data['content'][0]['text'] as String;
  }
}
```

---

## 🧮 Simulateur

### Crédit
```
M = P × [r(1+r)^n] / [(1+r)^n - 1]
```
### Épargne
```
F = PMT × [(1+r)^n - 1] / r
```
Jamais de formule visible — toujours un résumé humain.

---

## 📊 Score de santé financière

Calculé sur toutes transactions confondues (tous opérateurs).

**Condition préalable :** au moins 7 jours d'historique depuis la première transaction.
En dessous : afficher "Pas encore assez de données — continue à enregistrer tes
transactions, ton score apparaîtra bientôt." Sans chiffre, sans couleur sémantique.

```
Score = (taux_epargne × 40 + regularite × 30 + maitrise_budget × 30)

taux_epargne    = min(1.0, (revenus_30j - depenses_30j) / revenus_30j)
regularite      = min(1.0, nb_semaines_avec_au_moins_1_revenu / 4)
maitrise_budget = depenses_30j < revenus_30j * 0.9 ? 1.0 : 0.0

Si revenus_30j == 0 → score = 0
Exclure les 'internal_transfer' du calcul.
```

Labels :
- < 7 jours d'historique : état neutre
- 0–39  : "Situation fragile"  (danger)
- 40–69 : "À améliorer"        (warning)
- 70–89 : "Bonne gestion"      (success)
- 90–100: "Excellent !"        (success + accent)

---

## ⚙️ Conventions de code

1. **Langue du code :** anglais | **Langue de l'UI :** français uniquement
2. Screens : `NomScreen` | Widgets : `AppNom` | Services : `NomService` | Providers : `nomProvider`
3. **Pas de `setState`** dans les screens principaux — Riverpod uniquement
4. Chaque feature dans son propre dossier sous `lib/features/`
5. **Tout montant** passe par `formatters.dart` avant affichage
6. **Jamais de `double` pour les montants** — toujours `int` en centimes
7. Pas de magic strings — utiliser des constantes

---

## 🚀 Ordre de développement recommandé

```
Phase 1 — Fondation (offline)                        [COMPLÉTÉ]
  [x] Setup Hive + modèles
  [x] Navigation bottom bar
  [x] Écran Transactions (liste + ajout manuel)
  [x] Dashboard basique (totaux du mois)

Phase 2 — Valeur ajoutée                             [COMPLÉTÉ]
  [x] Graphiques fl_chart (dépenses par catégorie)
  [x] Simulateur crédit + épargne
  [x] Score de santé financière (corriger seuil 7 jours)
  [x] Objectifs d'épargne
  [x] Filtre opérateur (Tout/Orange/Moov/Manuel) — Transactions + Dashboard
  [x] Badges visuels opérateur sur chaque card de transaction
  [x] Onboarding (périmètre + numéro téléphone + opérateurs)
  [x] Modèle WalletBalance + affichage soldes Dashboard
  [x] Historique des soldes dans le temps (graphique fl_chart)
  [x] Alertes solde bas (seuil paramétrable dans settings)
  [x] Export CSV (share_plus)

Phase 3 — Intelligence                              [COMPLÉTÉ]
  [x] Modèle Contact (typeId: 4) + contact_service.dart
  [x] contacts_screen.dart + contact_detail_screen.dart
  [x] sms_parser_service.dart (Orange + Moov, tous formats)
  [x] Confirmation utilisateur avant enregistrement SMS
  [x] Alimentation automatique des contacts depuis SMS parsés
  [x] Solde net entre contacts + bouton "Marquer comme soldé"
  [x] Gestion SMS non reconnus (badge paramètres)
  [x] Mise à jour WalletBalance après chaque SMS parsé
  [x] Alertes solde bas déclenchées après parsing SMS
  [x] Détection d'anomalies (dépenses inhabituelles)

Phase 4 — IA conversationnelle                       [COMPLÉTÉ]
  [x] Vérification connectivité avant tout appel API
  [x] Chat avec Claude API (claude-sonnet-4-6)
  [x] Contexte financier multi-opérateurs injecté automatiquement
```

---

## ❌ Ce qu'il ne faut PAS faire

- Ne jamais utiliser `ThemeData.light()`
- Ne jamais hardcoder une couleur en dehors de `app_colors.dart`
- Ne jamais enregistrer un SMS sans confirmation utilisateur
- Ne jamais appeler l'API Claude sans vérifier la connectivité
- Ne jamais afficher une formule mathématique à l'utilisateur
- Ne jamais utiliser `double` pour les montants — toujours `int` centimes
- Ne jamais utiliser le package `telephony` (abandonné) — utiliser `flutter_sms_inbox`
- Ne jamais afficher un score si historique < 7 jours
- Ne jamais enregistrer le montant seul (sans frais) pour les transactions Moov :
  toujours utiliser le champ "Total"
- Ne jamais créer un doublon de contact si le numéro normalisé existe déjà

---

*Dernière mise à jour : Juillet 2026*
