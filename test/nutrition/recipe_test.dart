import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/network/dio_client.dart';
import 'package:fit_tracker_app/core/theme/app_theme.dart';
import 'package:fit_tracker_app/features/auth/data/services/auth_service.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/data/services/nutrition_service.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/screens/nutrition_screen.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/screens/recipe_screen.dart';

import '../helpers/legible_texts.dart';

Map<String, dynamic> _recipe({String step = 'Dora el pollo.', String tip = ''}) => {
      'minutes': 30,
      'difficulty': 'Fácil',
      'ingredients': [
        {'name': 'pechuga de pollo', 'quantity': 150, 'unit': 'g'},
        {'name': 'huevo', 'quantity': 1, 'unit': 'unidad'},
        {'name': 'sal', 'quantity': 0, 'unit': 'al gusto'},
      ],
      'steps': [step, 'Sirve caliente.'],
      'batch_tip': 'Usa una olla más grande.',
      'tips': [if (tip.isNotEmpty) tip],
    };

Map<String, dynamic> _meal(String title, [Map<String, dynamic>? recipe]) => {
      'meal': 'Almuerzo',
      'title': title,
      'detail': '150 g de pollo',
      'calories': 520,
      'protein_g': 42,
      'recipe': ?recipe,
    };

DietPlan _plan(List<Map<String, dynamic>> meals) => DietPlan.fromJson({
      'id': 7,
      'goal': 'lose',
      'calories': 2000,
      'plan': {
        'summary': '',
        'tips': [],
        'days': [for (final day in ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo']) {'day': day, 'meals': meals}],
      },
    });

class _Server extends NutritionService {
  _Server() : super(DioClient());

  /// Respuestas en orden: una receta o un error.
  final answers = <Object>[];
  final requests = <Map<String, Object>>[];

  @override
  Future<Response> getRecipe(
      {required int planId, required int day, required int meal, bool another = false}) async {
    requests.add({'plan': planId, 'day': day, 'meal': meal, 'another': another});
    final answer = answers.removeAt(0);
    if (answer is! Map) throw answer;
    return Response(requestOptions: RequestOptions(), statusCode: 200, data: {'recipe': answer});
  }
}

DioException _busy() => DioException(
      requestOptions: RequestOptions(),
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: 503,
        data: {'message': 'El asistente está muy ocupado ahora.'},
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _Server server;
  late NutritionController nutrition;

  setUpAll(() async {
    await initializeDateFormatting('es_ES');
    await loadAppFont();
  });
  setUp(() {
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/local_auth'), (_) async => false);
    SharedPreferences.setMockInitialValues({'ai_nutrition_consent': true});
    Get.put<AuthController>(AuthController(AuthService(DioClient())));
    server = _Server();
    nutrition = Get.put(NutritionController(server));
  });
  tearDown(Get.reset);

  Future<void> open(WidgetTester tester, Widget screen, {bool dark = false}) async {
    tester.view.physicalSize = const Size(1170, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: screen,
    ));
    await tester.pumpAndSettle();
  }

  group('cantidades según cuántos comen', () {
    void expectAmounts(double quantity, String unit, Map<int, String> amounts) {
      amounts.forEach((people, amount) => expect(
          RecipeIngredient('x', quantity, unit).amountFor(people).replaceAll('\u00A0', ' '), amount,
          reason: '$quantity $unit × $people'));
    }

    test('gramos y mililitros se redondean a algo que se pueda medir', () {
      expectAmounts(150, 'g', {1: '150 g', 3: '450 g', 8: '1,2 kg'});
      expectAmounts(62, 'g', {1: '60 g', 2: '125 g'});
      expectAmounts(3, 'g', {1: '3 g', 4: '12 g'});
      expectAmounts(0.3, 'g', {1: '1 g'});
      expectAmounts(250, 'ml', {1: '250 ml', 4: '1 L', 6: '1,5 L'});
    });

    test('tazas, cucharadas y unidades van en fracciones y en plural', () {
      expectAmounts(0.25, 'taza', {1: '¼ taza', 3: '¾ taza', 4: '1 taza', 6: '1½ tazas'});
      expectAmounts(0.33, 'taza', {1: '⅓ taza', 2: '⅔ taza', 3: '1 taza', 4: '1⅓ tazas'});
      expectAmounts(0.17, 'taza', {1: '2¾ cucharadas', 2: '⅓ taza', 3: '½ taza'});
      expectAmounts(0.5, 'unidad', {1: '½ unidad', 2: '1 unidad', 5: '2½ unidades'});
      expectAmounts(1, 'cucharadita', {1: '1 cucharadita', 12: '12 cucharaditas'});
      expectAmounts(0.05, 'cucharada', {1: '¼ cucharada'});
    });

    test('lo que es al gusto no se multiplica', () {
      expectAmounts(0, 'pizca', {1: 'Al gusto', 6: 'Al gusto'});
      expectAmounts(1, 'al gusto', {4: 'Al gusto'});
    });
  });

  testWidgets('desde Mi dieta: pide permiso, trae la receta una vez y recuerda cuántos comen',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    nutrition.day.value = NutritionDay.fromJson({'totals': <String, dynamic>{}});
    nutrition.plan.value = _plan([_meal('Avena'), _meal('Arroz con pollo')]);
    server.answers.add(_recipe());
    await open(tester, const NutritionScreen());
    await tester.tap(find.text('Mi dieta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver receta').at(1));
    await tester.pumpAndSettle();
    expect(find.text('Asistente con IA'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(server.requests, isEmpty);
    expect(find.byType(RecipeScreen), findsNothing);

    await tester.tap(find.text('Ver receta').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acepto'));
    await tester.pumpAndSettle();
    expect(server.requests, [
      {'plan': 7, 'day': DateTime.now().weekday - 1, 'meal': 1, 'another': false},
    ]);
    expect(find.text('Arroz con pollo'), findsOneWidget);
    expect(find.text('Solo tu porción'), findsOneWidget);
    expect(find.text('150\u00A0g'), findsOneWidget);
    expect(find.text('Usa una olla más grande.'), findsNothing);

    await tester.tap(find.byTooltip('Una persona más'));
    await tester.tap(find.byTooltip('Una persona más'));
    await tester.pumpAndSettle();
    expect(find.text('3 porciones de 520 kcal'), findsOneWidget);
    expect(find.text('450\u00A0g'), findsOneWidget);
    expect(find.text('3 unidades'), findsOneWidget);
    expect(find.text('Usa una olla más grande.'), findsOneWidget);

    Get.back();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver receta').at(1));
    await tester.pumpAndSettle();
    expect(find.text('450\u00A0g'), findsOneWidget);
    expect(server.requests, hasLength(1));
  });

  testWidgets('una receta guardada se abre sin pedir nada al servidor', (tester) async {
    final plan = _plan([_meal('Arroz con pollo', _recipe(tip: 'Guárdalo dos días.'))]);
    await open(tester, RecipeScreen(plan: plan, day: 0, meal: 0));

    expect(find.text('Dora el pollo.'), findsOneWidget);
    expect(server.requests, isEmpty);
    expect(find.text('Guárdalo dos días.'), findsOneWidget);
    // El consejo para cocinar para varios no viene al caso.
    expect(find.text('Usa una olla más grande.'), findsNothing);
    // Con una persona no se puede bajar más.
    await tester.tap(find.byTooltip('Una persona menos'));
    await tester.pumpAndSettle();
    expect(find.text('Solo tu porción'), findsOneWidget);
  });

  testWidgets('si falla, explica por qué y deja reintentar', (tester) async {
    server.answers.addAll([_busy(), _recipe()]);
    await open(tester, RecipeScreen(plan: _plan([_meal('Arroz con pollo')]), day: 0, meal: 0));
    expect(find.text('El asistente está muy ocupado ahora.'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Dora el pollo.'), findsOneWidget);
  });

  testWidgets('otra forma de prepararlo reemplaza la receta, y si falla se queda la que había',
      (tester) async {
    server.answers.addAll([_busy(), _recipe(step: 'Hornea el pollo.')]);
    await open(tester, RecipeScreen(plan: _plan([_meal('Arroz con pollo', _recipe())]), day: 0, meal: 0));
    await tester.tap(find.text('Sirve caliente.'));

    await tester.tap(find.text('Prepararlo de otra forma'));
    await tester.pumpAndSettle();
    expect(find.text('El asistente está muy ocupado ahora.'), findsOneWidget);
    expect(find.text('Dora el pollo.'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('Prepararlo de otra forma'));
    await tester.pumpAndSettle();
    expect(server.requests.last['another'], true);
    expect(find.text('Hornea el pollo.'), findsOneWidget);
    expect(find.text('Dora el pollo.'), findsNothing);
    // Los pasos marcados eran de la otra receta.
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('marca los pasos y avisa al terminar', (tester) async {
    await open(tester, RecipeScreen(plan: _plan([_meal('Arroz con pollo', _recipe())]), day: 0, meal: 0));

    await tester.tap(find.text('Dora el pollo.'));
    await tester.pumpAndSettle();
    expect(find.text('¡Listo, buen provecho!'), findsNothing);
    await tester.tap(find.text('Sirve caliente.'));
    await tester.pumpAndSettle();
    expect(find.text('¡Listo, buen provecho!'), findsOneWidget);
    await tester.tap(find.text('Dora el pollo.'));
    await tester.pumpAndSettle();
    expect(find.text('¡Listo, buen provecho!'), findsNothing);
  });

  testWidgets('comparte la receta con las cantidades elegidas', (tester) async {
    SharedPreferences.setMockInitialValues({'recipe_people': 4});
    String? shared;
    messenger.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/share'), (call) async {
      shared = (call.arguments as Map)['text'] as String;
      return 'ok';
    });
    await open(tester, RecipeScreen(plan: _plan([_meal('Arroz con pollo', _recipe())]), day: 0, meal: 0));

    await tester.tap(find.byTooltip('Compartir receta'));
    await tester.pumpAndSettle();
    expect(shared!.replaceAll('\u00A0', ' '), '''
Arroz con pollo (4 personas)

Ingredientes
• Pechuga de pollo: 600 g
• Huevo: 4 unidades
• Sal: Al gusto

Preparación
1. Dora el pollo.
2. Sirve caliente.

Receta de mi dieta en Power Stack''');
  });

  for (final dark in [false, true]) {
    testWidgets('se lee bien en tema ${dark ? 'oscuro' : 'claro'}', (tester) async {
      SharedPreferences.setMockInitialValues({'recipe_people': 2});
      final plan = _plan([_meal('Arroz con pollo', _recipe(tip: 'Guárdalo dos días.'))]);
      await open(tester, RecipeScreen(plan: plan, day: 0, meal: 0), dark: dark);
      await tester.tap(find.text('Huevo'));
      await tester.tap(find.text('Dora el pollo.'));
      await tester.pumpAndSettle();

      expect(find.text('Guárdalo dos días.'), findsOneWidget);
      expect(await illegibleTexts(tester), isEmpty);
    });
  }
}
