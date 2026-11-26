// import 'package:provider/provider.dart';

// import 'counter_provider.dart';

// import 'package:flutter/material.dart';



// class AutoChenge extends StatelessWidget {
//   const AutoChenge({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final counting = context.watch<CounterProvider>;
//     return Scaffold(
//       appBar: AppBar(title: Text('Auto change apply by provider ')),
//       body: SafeArea(
//         child: Column(
//           children: [
//             Text('Count : ${counting.count}', style: TextStyle(fontSize: 30)),

//             ElevatedButton(
//               onPressed: () => {context.read<CounterProvider>().increment()},
//               child: Icon(Icons.add),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
