import 'package:flutter/material.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:checkout_contract/checkout_contract.dart';

void main() {
  final bus = MicroContractBus();

  bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((
    intent,
  ) async {
    return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
  });

  runApp(HostShellApp(bus: bus));
}

class HostShellApp extends StatelessWidget {
  final MicroContractBus bus;

  const HostShellApp({Key? key, required this.bus}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MFE Host Shell',
      theme: ThemeData(extensions: [MfeDesignTokens.baseline()]),
      home: HomePage(bus: bus),
    );
  }
}

class HomePage extends StatelessWidget {
  final MicroContractBus bus;

  const HomePage({Key? key, required this.bus}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Host Shell')),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            try {
              final result = await bus
                  .dispatch<StartCheckoutIntent, CartModifiedResult>(
                    StartCheckoutIntent(cartId: 'cart_123'),
                  );

              if (result is MicroCompleted<CartModifiedResult>) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Checkout successful for cart: ${result.result.cartId}',
                    ),
                  ),
                );
              }
            } catch (e) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Error: $e')));
            }
          },
          child: const Text('Start Checkout'),
        ),
      ),
    );
  }
}
