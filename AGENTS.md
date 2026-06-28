# AGENTS.md — Assistant Financier Intelligent (Afrique)

Ce fichier guide tout agent IA (Codex, Claude Code, Cursor, etc.) travaillant sur ce projet.
Lis-le entièrement avant d'écrire la moindre ligne de code.

---

## 🎯 Vision du projet

Une application mobile Flutter qui aide les utilisateurs d'Afrique de l'Ouest à mieux gérer
leurs finances personnelles. Elle lit automatiquement les SMS Orange Money, classe les
transactions, simule des décisions financières, et propose un assistant IA conversationnel.

**Utilisateur cible :** Jeune adulte urbain en Afrique de l'Ouest, utilisant Orange Money
au quotidien, connecté de façon intermittente.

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
│   │   └── goal.dart
│   ├── services/
│   │   ├── hive_service.dart     # Init et accès Hive
│   │   ├── sms_parser_service.dart
│   │   └── ai_service.dart       # Appels API Claude (online uniquement)
│   └── utils/
│       ├── formatters.dart       # Formatage FCFA, dates
│       └── connectivity.dart     # Vérification réseau
├── features/
│   ├── dashboard/
│   │   ├── dashboard_screen.dart
│   │   └── widgets/
│   ├── transactions/
│   │   ├── transactions_screen.dart
│   │   ├── add_transaction_screen.dart
│   │   └── widgets/
│   ├── simulator/
│   │   ├── simulator_screen.dart
│   │   └── widgets/
│   ├── assistant/
│   │   ├── assistant_screen.dart
│   │   └── widgets/
│   └── settings/
│       └── settings_screen.dart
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

  # SMS
  telephony: ^0.2.0

  # Notifications locales
  flutter_local_notifications: ^17.0.0

  # Réseau (pour l'IA)
  http: ^1.2.1
  connectivity_plus: ^6.0.3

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

  // Neutres
  static const background    = Color(0xFF0D1117); // Fond sombre profond
  static const surface       = Color(0xFF161B22); // Cartes
  static const surfaceLight  = Color(0xFF21262D); // Cartes secondaires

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
  // Chiffres financiers — toujours cette police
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
2. **Border radius : 16px** pour les cartes, 12px pour les boutons, 8px pour les chips
3. **L'accent doré (`#E8A020`) est réservé** aux montants importants, CTA principal, score
4. **Ombres** : utiliser `BoxShadow` avec `color: Colors.black45` uniquement
5. **Animations** : utiliser `flutter_animate` pour les entrées d'écran (fadeIn + slideY, 300ms)
6. **Pas d'AppBar classique** — utiliser des headers custom intégrés dans le scroll
7. **Chiffres financiers** toujours en `JetBrains Mono`
8. **Formatage FCFA** : `150 000 FCFA` (espace comme séparateur de milliers, pas de virgule)

---

## 🗃️ Modèles de données Hive

```dart
// lib/core/models/transaction.dart
@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0) String id;           // UUID
  @HiveField(1) double amount;       // Montant en FCFA
  @HiveField(2) String type;         // 'income' | 'expense' | 'transfer'
  @HiveField(3) String categoryId;   // Référence vers Category
  @HiveField(4) DateTime date;
  @HiveField(5) String description;
  @HiveField(6) String source;       // 'manual' | 'sms'
  @HiveField(7) String? rawSms;      // SMS original si source = 'sms'
}

// lib/core/models/category.dart
@HiveType(typeId: 1)
class Category extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;         // ex: 'Transport', 'Nourriture'
  @HiveField(2) String icon;         // emoji ou nom d'icône
  @HiveField(3) String color;        // hex string
}

// lib/core/models/goal.dart
@HiveType(typeId: 2)
class Goal extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String name;         // ex: 'Acheter une moto'
  @HiveField(2) double targetAmount;
  @HiveField(3) double savedAmount;
  @HiveField(4) DateTime deadline;
  @HiveField(5) bool isCompleted;
}
```

---

## 📲 Parsing SMS Orange Money

Les formats SMS Orange Money courants à gérer :

```
// Envoi d'argent
"Vous avez envoye XXXXX FCFA a [NOM] le [DATE]. Frais: XXX FCFA. Solde: XXXXX FCFA"

// Réception d'argent
"Vous avez recu XXXXX FCFA de [NOM] le [DATE]. Solde: XXXXX FCFA"

// Retrait
"Retrait de XXXXX FCFA effectue le [DATE] chez [AGENT]. Frais: XXX FCFA. Solde: XXXXX FCFA"

// Paiement marchand
"Paiement de XXXXX FCFA a [MARCHAND] le [DATE]. Solde: XXXXX FCFA"

// Dépôt
"Depot de XXXXX FCFA effectue le [DATE]. Solde: XXXXX FCFA"
```

**Règle importante :** Après parsing, toujours demander confirmation à l'utilisateur
avant d'enregistrer. Ne jamais enregistrer silencieusement.

---

## 🤖 Intégration IA (Claude API)

L'IA n'est activée que si `connectivity_plus` confirme une connexion active.

```dart
// lib/core/services/ai_service.dart

class AiService {
  static const _apiUrl = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-sonnet-4-6';

  // Construire le contexte financier de l'utilisateur
  static String buildFinancialContext(List<Transaction> transactions) {
    final totalIncome = transactions
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpense = transactions
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);
    return '''
Contexte financier de l'utilisateur (30 derniers jours) :
- Revenus totaux : ${totalIncome.toStringAsFixed(0)} FCFA
- Dépenses totales : ${totalExpense.toStringAsFixed(0)} FCFA
- Solde estimé : ${(totalIncome - totalExpense).toStringAsFixed(0)} FCFA
- Nombre de transactions : ${transactions.length}
''';
  }

  static Future<String> chat(String userMessage, String financialContext) async {
    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': _model,
        'max_tokens': 1000,
        'system': '''Tu es un assistant financier personnel pour un utilisateur en Afrique de l'Ouest.
Tu réponds en français, de façon claire et concise.
Tu utilises toujours le FCFA comme devise.
Tu es bienveillant, pratique, et tu évites le jargon financier complexe.
$financialContext''',
        'messages': [
          {'role': 'user', 'content': userMessage}
        ],
      }),
    );
    final data = jsonDecode(response.body);
    return data['content'][0]['text'] as String;
  }
}
```

---

## 🧮 Logique du simulateur

### Crédit (mensualité)
```
M = P × [r(1+r)^n] / [(1+r)^n - 1]
P = montant emprunté
r = taux mensuel (taux annuel / 12)
n = durée en mois
```

### Épargne avec versements réguliers
```
F = PMT × [(1+r)^n - 1] / r
PMT = versement mensuel
r   = taux mensuel
n   = nombre de mois
```

**Affichage :** Jamais de formule visible. Toujours un résumé humain :
> "Tu vas payer **45 000 FCFA / mois** pendant **12 mois**, soit **540 000 FCFA** au total."

---

## 📊 Score de santé financière

Calculé localement, entre 0 et 100 :

```
Score = (
  taux_epargne    × 40  +   // épargne / revenu
  regularite      × 30  +   // régularité des revenus
  maitrise_budget × 30      // dépenses < budget défini
) / 100
```

Labels :
- 0–39 : "Situation fragile" (rouge)
- 40–69 : "À améliorer" (orange)
- 70–89 : "Bonne gestion" (vert clair)
- 90–100 : "Excellent !" (vert + accent doré)

---

## ⚙️ Conventions de code

1. **Langue du code :** anglais (variables, fonctions, commentaires)
2. **Langue de l'UI :** français uniquement
3. **Nommage :**
   - Screens : `NomScreen` (ex: `DashboardScreen`)
   - Widgets réutilisables : `AppNom` (ex: `AppCard`, `AppButton`)
   - Services : `NomService`
   - Providers Riverpod : `nomProvider`
4. **Pas de `setState`** dans les screens principaux — utiliser Riverpod
5. **Chaque feature** dans son propre dossier sous `lib/features/`
6. **Tout montant** passe par `formatters.dart` avant affichage
7. **Pas de magic strings** — utiliser des constantes

---

## 🚀 Ordre de développement recommandé

```
Phase 1 — Fondation (offline)
  [ ] Setup Hive + modèles
  [ ] Navigation bottom bar
  [ ] Écran Transactions (liste + ajout manuel)
  [ ] Dashboard basique (totaux du mois)

Phase 2 — Valeur ajoutée
  [ ] Graphiques fl_chart (dépenses par catégorie)
  [ ] Simulateur crédit + épargne
  [ ] Score de santé financière
  [ ] Objectifs d'épargne

Phase 3 — Intelligence
  [ ] Parsing SMS Orange Money
  [ ] Confirmation avant enregistrement SMS
  [ ] Détection d'anomalies (alertes)

Phase 4 — IA conversationnelle
  [ ] Vérification connectivité
  [ ] Chat avec Claude API
  [ ] Contexte financier injecté automatiquement
```

---

## ❌ Ce qu'il ne faut PAS faire

- Ne jamais utiliser `ThemeData.light()` — le thème est sombre
- Ne jamais hardcoder une couleur en dehors de `app_colors.dart`
- Ne jamais enregistrer un SMS sans confirmation utilisateur
- Ne jamais appeler l'API Claude sans vérifier la connectivité d'abord
- Ne jamais afficher une formule mathématique à l'utilisateur
- Ne jamais utiliser `double` pour des calculs financiers critiques → utiliser `int` (centimes)

---

*Dernière mise à jour : Juin 2026*
