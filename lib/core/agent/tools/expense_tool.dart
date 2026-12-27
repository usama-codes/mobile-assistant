import 'package:googleai_dart/googleai_dart.dart';
import 'package:mobile_assistant/core/agent/agent_tool.dart';
import 'package:mobile_assistant/core/db/expense_repository.dart';
import 'package:mobile_assistant/shared/models/expense_item.dart';

class ExpenseTool implements AgentTool {
  ExpenseTool(this._repo);
  final ExpenseRepository _repo;

  @override
  String get name => 'expense_tool';

  @override
  String get description => 'Log and query expenses or receipts.';

  @override
  List<FunctionDeclaration> get declarations => [
    FunctionDeclaration(
      name: 'log_expense',
      description: 'Log an expense to the database',
      parameters: Schema(
        type: SchemaType.object,
        properties: {
          'amount': Schema(type: SchemaType.number),
          'vendor': Schema(type: SchemaType.string),
          'date': Schema(type: SchemaType.string, description: 'ISO 8601 date'),
          'category': Schema(type: SchemaType.string),
        },
        required: ['amount', 'vendor', 'date', 'category'],
      ),
    ),
    FunctionDeclaration(
      name: 'get_expenses',
      description: 'Get a list of logged expenses',
      parameters: Schema(type: SchemaType.object, properties: {}),
    ),
  ];

  @override
  bool canHandle(String functionName) =>
      {'log_expense', 'get_expenses'}.contains(functionName);

  @override
  Future<String> execute(String action, Map<String, dynamic> params) async {
    if (action == 'log_expense') {
      final item = ExpenseItem(
        amount: (params['amount'] as num).toDouble(),
        vendor: params['vendor'] as String,
        date: params['date'] as String,
        category: params['category'] as String,
      );
      await _repo.addExpense(item);
      return 'Expense of \$${item.amount} at ${item.vendor} logged successfully.';
    } else if (action == 'get_expenses') {
      final items = await _repo.getAllExpenses();
      if (items.isEmpty) return 'No expenses found.';
      return items
          .map(
            (e) => '- \${e.amount} at ${e.vendor} on ${e.date} (${e.category})',
          )
          .join('\n');
    }
    return 'Unknown action: $action';
  }
}
