# ImageFlow Project Memory

## Project Structure
- Project root: `/Users/alexanderkarpenko/Developer/Codeway`
- Flutter app: `application/` (package name: `application`)
- Docs + plan: `docs/DEV_PLAN.md`, `docs/flutter-case.md`
- Figma mocks: `docs/figma-mockups/v6-screens.html` (source of truth for UI)
- Design tokens CSS: `docs/figma-mockups/styles.css`

## Architecture
- Clean Architecture: domain / data / presentation per feature
- Feature-first under `lib/features/{feature_name}/{data,domain,presentation}/`
- Design system under `lib/design_system/tokens/` and `lib/design_system/widgets/`
- GetX for state management, routing, and DI
- Hive for local storage (initialized in main.dart)
- Abstract classes use `abstract final class` pattern (not `abstract class` alone)

## Naming Conventions
- Token classes: `AppColors`, `AppSpacing`, `AppRadii`, `AppTypography`, `AppGradients`, `AppShadows`
- Use `abstract final class` for utility/token classes (no instantiation)
- Routes class: `AppRoutes` (abstract)
- Theme class: `AppTheme` (abstract)
- Controllers: `{Feature}Controller extends GetxController`

## Key Dependencies (pubspec.yaml)
- SDK: ^3.11.0
- get: ^4.7.2, hive: ^2.2.3, hive_flutter: ^1.1.0
- camera: ^0.11.1, image_picker: ^1.1.2, image: ^4.5.3
- google_mlkit_face_detection: ^0.12.0, google_mlkit_text_recognition: ^0.14.0
- pdf: ^3.11.2, path_provider: ^2.1.5

## Design Token Values (from v6 Figma)
- Background: #1A1A24, Surface: #232432, SurfaceContainer: #28283B
- Primary: #EC6470, PrimaryDark: #EB546D, PrimaryLight: #EC6971
- TextPrimary: #FFFFFF, TextSecondary: #6B6A75
- Divider: #353543, Error: #CF6679
- Font: SF Pro Display (.SF Pro Display on Apple)
- Radii: xs=8, sm=12, md=16, lg=20, xl=28, full=999
- FAB shadow: 0 6px 20px rgba(236,100,112,0.4)

## Widget Patterns
- Widgets under `lib/design_system/widgets/` use `StatelessWidget` with `const` constructors
- Buttons use `GestureDetector` (not Material buttons) for full custom styling
- `showAppBottomSheet()` is a top-level function (not a widget)
- `showAppSnackbar()` is a top-level function using `ScaffoldMessenger`
- `AppStateIcon` has named constructors: `.muted()` and `.error()`
- `AppActionBar` uses `ActionBarItem` data class for items
- `AppHistoryTile` wraps content in `Dismissible` when `onDismissed` is provided
- Dart 3.11: use `?element` null-aware syntax in list literals (linter: `use_null_aware_elements`)
- Barrel exports: `tokens/tokens.dart` and `widgets/widgets.dart` with `library;` directive

## Completed Tasks
- M1 Tokens: All 6 token files created and passing analysis
- M1 Theme: `AppTheme.dark` in `lib/app/theme.dart` using design tokens; `app.dart` references `AppTheme.dark`
- M1 Widgets: All 13 reusable widgets + 2 barrel exports created, `flutter analyze` clean
