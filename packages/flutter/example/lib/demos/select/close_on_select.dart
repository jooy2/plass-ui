import 'package:flutter/widgets.dart';
import 'package:plass_ui/plass_ui.dart';

const List<PlSelectOption<String>> _toppings = <PlSelectOption<String>>[
  PlSelectOption<String>(value: 'basil', label: Text('Basil')),
  PlSelectOption<String>(value: 'olives', label: Text('Olives')),
  PlSelectOption<String>(value: 'mushrooms', label: Text('Mushrooms')),
  PlSelectOption<String>(value: 'peppers', label: Text('Peppers')),
];

const List<PlSelectOption<String>> _sizes = <PlSelectOption<String>>[
  PlSelectOption<String>(value: 'small', label: Text('Small')),
  PlSelectOption<String>(value: 'medium', label: Text('Medium')),
  PlSelectOption<String>(value: 'large', label: Text('Large')),
];

class SelectCloseOnSelect extends StatefulWidget {
  const SelectCloseOnSelect({super.key});

  @override
  State<SelectCloseOnSelect> createState() => _SelectCloseOnSelectState();
}

class _SelectCloseOnSelectState extends State<SelectCloseOnSelect> {
  List<String> _picked = <String>[];
  String? _size = 'medium';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.start,
        children: <Widget>[
          PlSelect<String>.multiple(
            label: const Text('Closes on each pick'),
            closeOnSelect: true,
            options: _toppings,
            value: _picked,
            onChanged: (List<String> next) => setState(() => _picked = next),
          ),
          PlSelect<String>(
            label: const Text('Stays open'),
            closeOnSelect: false,
            indicator: PlSelectIndicator.radio,
            options: _sizes,
            value: _size,
            onChanged: (String? next) => setState(() => _size = next),
          ),
        ],
      ),
    );
  }
}
