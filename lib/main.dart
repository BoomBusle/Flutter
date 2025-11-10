import 'package:flutter/material.dart';

void main() => runApp(const CookBookApp());

class CookBookApp extends StatefulWidget {
  const CookBookApp({super.key});
  @override
  State<CookBookApp> createState() => _CookBookAppState();
}

class _CookBookAppState extends State<CookBookApp> {
  final List<Product> _products = Product.samples();
  void _addProduct(Product p) {
    setState(() => _products.add(p));
  }

  void _updateProduct(Product updated) {
    final i = _products.indexWhere((e) => e.id == updated.id);
    if (i != -1) {
      setState(() => _products[i] = updated);
    }
  }

  void _deleteProduct(Product p) {
    setState(() => _products.removeWhere((e) => e.id == p.id));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Довідник кухарки',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      routes: {
        '/': (_) => HomePage(
              products: _products,
              onAdd: _addProduct,
              onDelete: _deleteProduct,
              onUpdate: _updateProduct,
            ),
        '/add': (_) => AddEditProductPage(
              onSave: _addProduct,
            ),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/details') {
          final p = settings.arguments as Product;
          return MaterialPageRoute(
            builder: (_) => ProductDetailsPage(
              product: p,
              onDelete: _deleteProduct,
              onEdit: (edited) => _updateProduct(edited),
            ),
          );
        }
        if (settings.name == '/edit') {
          final p = settings.arguments as Product;
          return MaterialPageRoute(
            builder: (_) => AddEditProductPage(
              existing: p,
              onSave: (edited) => _updateProduct(edited),
            ),
          );
        }
        return null;
      },
    );
  }
}

class Product {
  final String id;
  String name;
  String unit;
  double qty;
  double price;

  double get total => qty * price;

  Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.qty,
    required this.price,
  });

  Product copyWith({
    String? id,
    String? name,
    String? unit,
    double? qty,
    double? price,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      qty: qty ?? this.qty,
      price: price ?? this.price,
    );
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();
  static List<Product> samples() => [
        Product(id: newId(), name: 'Борошно', unit: 'кг', qty: 3, price: 28),
        Product(
            id: newId() + newId(),
            name: 'Молоко',
            unit: 'л',
            qty: 5,
            price: 32),
        Product(
            id: newId() + newId() + newId(),
            name: 'Яйця',
            unit: 'шт',
            qty: 30,
            price: 4.5),
        Product(
            id: newId() + newId() + newId() + newId(),
            name: 'Цукор',
            unit: 'кг',
            qty: 1.5,
            price: 35),
        Product(
            id: newId() + newId() + newId() + newId() + newId(),
            name: 'Олія',
            unit: 'л',
            qty: 2,
            price: 65),
      ];
}

class HomePage extends StatefulWidget {
  final List<Product> products;
  final void Function(Product) onAdd;
  final void Function(Product) onDelete;
  final void Function(Product) onUpdate;

  const HomePage({
    super.key,
    required this.products,
    required this.onAdd,
    required this.onDelete,
    required this.onUpdate,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _query = '';
  String _unitQuick = 'всі';
  List<Product> get _visible {
    final base = widget.products.where((p) {
      final unitOk = _unitQuick == 'всі' || p.unit == _unitQuick;
      return unitOk && matchesQuery(p, _query);
    }).toList();
    base.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return base;
  }

  bool matchesQuery(Product p, String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return true;
    final tokens = q.split(RegExp(r'\s+'));
    bool matchToken(String t) {
      final unitRe = RegExp(r'^unit:(.+)$');
      final nameRe = RegExp(r'^name:(.+)$');
      final qtyRe = RegExp(r'^qty(<=|>=|=|<|>)(\d+(?:\.\d+)?)$');
      final priceRe =
          RegExp(r'^(price|cost|вартість)(<=|>=|=|<|>)(\d+(?:\.\d+)?)$');

      if (unitRe.hasMatch(t)) {
        final v = unitRe.firstMatch(t)!.group(1)!.trim();
        return p.unit.toLowerCase().contains(v);
      }
      if (nameRe.hasMatch(t)) {
        final v = nameRe.firstMatch(t)!.group(1)!.trim();
        return p.name.toLowerCase().contains(v);
      }
      if (qtyRe.hasMatch(t)) {
        final m = qtyRe.firstMatch(t)!;
        final op = m.group(1)!;
        final val = double.parse(m.group(2)!);
        return _cmp(p.qty, op, val);
      }
      if (priceRe.hasMatch(t)) {
        final m = priceRe.firstMatch(t)!;
        final op = m.group(2)!;
        final val = double.parse(m.group(3)!);
        return _cmp(p.price, op, val);
      }
      return p.name.toLowerCase().contains(t) ||
          p.unit.toLowerCase().contains(t);
    }

    return tokens.every(matchToken);
  }

  bool _cmp(double x, String op, double y) {
    switch (op) {
      case '<':
        return x < y;
      case '>':
        return x > y;
      case '<=':
        return x <= y;
      case '>=':
        return x >= y;
      case '=':
        return x == y;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Довідник кухарки'),
        actions: [
          IconButton(
            tooltip: 'Довідка по пошуку',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => const _SearchHelpDialog(),
            ),
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Пошук / довільний запит',
                hintText: 'приклади: "цукор", "unit:кг", "qty>=2", "price<50"',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final u in const ['всі', 'кг', 'л', 'шт'])
                  ChoiceChip(
                    label: Text('$u'),
                    selected: _unitQuick == u,
                    onSelected: (_) => setState(() => _unitQuick = u),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ProductList(
              products: _visible,
              onTap: (p) =>
                  Navigator.pushNamed(context, '/details', arguments: p),
              onDelete: widget.onDelete,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.pushNamed(context, '/add');
        },
        label: const Text('Додати'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}

class ProductList extends StatelessWidget {
  final List<Product> products;
  final void Function(Product) onTap;
  final void Function(Product) onDelete;
  const ProductList({
    super.key,
    required this.products,
    required this.onTap,
    required this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Center(child: Text('Нічого не знайдено'));
    }
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (_, i) {
        final p = products[i];
        return Dismissible(
          key: ValueKey(p.id),
          background: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 16),
            color: Colors.red.withOpacity(0.2),
            child: const Icon(Icons.delete),
          ),
          onDismissed: (_) => onDelete(p),
          child: ProductTile(
            product: p,
            onTap: () => onTap(p),
            onDelete: () => onDelete(p),
          ),
        );
      },
    );
  }
}

class ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const ProductTile({
    super.key,
    required this.product,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(product.name),
      subtitle: Text(
          'К-сть: ${product.qty} ${product.unit} • Ціна: ${product.price.toStringAsFixed(2)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${product.total.toStringAsFixed(2)} ₴'),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class ProductDetailsPage extends StatelessWidget {
  final Product product;
  final void Function(Product) onEdit;
  final void Function(Product) onDelete;

  const ProductDetailsPage({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _kv('Назва', product.name),
                  _kv('Одиниця виміру', product.unit),
                  _kv('Кількість', '${product.qty} ${product.unit}'),
                  _kv('Ціна за одиницю',
                      '${product.price.toStringAsFixed(2)} ₴'),
                  const Divider(),
                  _kv('Загалом на складі',
                      '${product.total.toStringAsFixed(2)} ₴'),
                  const Spacer(),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
                          final edited = await Navigator.pushNamed(
                            context,
                            '/edit',
                            arguments: product,
                          ) as Product?;
                          if (edited != null) onEdit(edited);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Редагувати'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          onDelete(product);
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Видалити'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(width: 180, child: Text('$k:')),
            Expanded(
              child: Text(
                v,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}

class AddEditProductPage extends StatelessWidget {
  final Product? existing;
  final void Function(Product) onSave;

  const AddEditProductPage({
    super.key,
    this.existing,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final isEdit = existing != null;
    return Scaffold(
      appBar:
          AppBar(title: Text(isEdit ? 'Редагувати продукт' : 'Додати продукт')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ProductForm(
          initial: existing,
          onSubmit: (p) {
            onSave(p);
            Navigator.pop(context, p);
          },
        ),
      ),
    );
  }
}

class ProductForm extends StatefulWidget {
  final Product? initial;
  final void Function(Product) onSubmit;

  const ProductForm({
    super.key,
    this.initial,
    required this.onSubmit,
  });

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  String _unit = 'кг';
  late final TextEditingController _qty =
      TextEditingController(text: widget.initial?.qty.toString() ?? '');
  late final TextEditingController _price =
      TextEditingController(text: widget.initial?.price.toString() ?? '');

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) _unit = widget.initial!.unit;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Назва продукту'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Вкажіть назву' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _unit,
            items: const ['кг', 'л', 'шт']
                .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                .toList(),
            onChanged: (v) => setState(() => _unit = v ?? 'кг'),
            decoration: const InputDecoration(labelText: 'Одиниці виміру'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _qty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Кількість'),
            validator: _numValidator,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration:
                const InputDecoration(labelText: 'Вартість за одиницю, ₴'),
            validator: _numValidator,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              if (_formKey.currentState?.validate() != true) return;
              final p = (widget.initial ??
                      Product(
                        id: Product.newId(),
                        name: '',
                        unit: _unit,
                        qty: 0,
                        price: 0,
                      ))
                  .copyWith(
                name: _name.text.trim(),
                unit: _unit,
                qty: double.parse(_qty.text.replaceAll(',', '.')),
                price: double.parse(_price.text.replaceAll(',', '.')),
              );
              widget.onSubmit(p);
            },
            icon: const Icon(Icons.save),
            label: Text(widget.initial == null ? 'Додати' : 'Зберегти'),
          )
        ],
      ),
    );
  }

  String? _numValidator(String? v) {
    if (v == null || v.trim().isEmpty) return 'Обов’язкове поле';
    final parsed = double.tryParse(v.replaceAll(',', '.'));
    if (parsed == null) return 'Невірне число';
    if (parsed < 0) return 'Має бути ≥ 0';
    return null;
  }
}

class _SearchHelpDialog extends StatelessWidget {
  const _SearchHelpDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Пошук / довільний запит'),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Пишіть текст або ключі через пробіл:'),
          SizedBox(height: 8),
          Text('• unit:кг  — фільтр за одиницею'),
          Text('• name:молоко — пошук у назві'),
          Text('• qty>=2, qty<10 — фільтр за кількістю'),
          Text('• price<50, price=32 — фільтр за ціною'),
          SizedBox(height: 8),
          Text('Можна змішувати:  unit:кг qty>=2 price<50'),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('OK')),
      ],
    );
  }
}
