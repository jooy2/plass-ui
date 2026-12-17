import 'package:flutter/widgets.dart';
import 'package:plass_ui/plass_ui.dart';

const List<PlSelectOption<String>> _cities = <PlSelectOption<String>>[
  PlSelectOption<String>(value: 'seoul', label: Text('Seoul')),
  PlSelectOption<String>(value: 'lisbon', label: Text('Lisbon')),
  PlSelectOption<String>(value: 'quito', label: Text('Quito')),
  PlSelectOption<String>(value: 'reykjavik', label: Text('Reykjavík')),
  PlSelectOption<String>(value: 'montevideo', label: Text('Montevideo')),
];

class SelectMultiple extends StatefulWidget {
  const SelectMultiple({super.key});

  @override
  State<SelectMultiple> createState() => _SelectMultipleState();
}

class _SelectMultipleState extends State<SelectMultiple> {
  List<String> _chosen = <String>['lisbon', 'seoul'];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: <Widget>[
          PlSelect<String>.multiple(
            label: const Text('Cities'),
            placeholder: const Text('Pick a few'),
            options: _cities,
            value: _chosen,
            onChanged: (List<String> next) => setState(() => _chosen = next),
          ),
          PlTypography('value: $_chosen', level: PlTypographyLevel.caption),
        ],
      ),
    );
  }
}
