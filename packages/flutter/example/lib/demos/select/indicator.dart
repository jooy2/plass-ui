import 'package:flutter/widgets.dart';
import 'package:plass_ui/plass_ui.dart';

const List<PlSelectOption<String>> _plans = <PlSelectOption<String>>[
  PlSelectOption<String>(value: 'starter', label: Text('Starter')),
  PlSelectOption<String>(value: 'team', label: Text('Team')),
  PlSelectOption<String>(value: 'enterprise', label: Text('Enterprise')),
];

const List<PlSelectOption<String>> _extras = <PlSelectOption<String>>[
  PlSelectOption<String>(value: 'backups', label: Text('Backups')),
  PlSelectOption<String>(value: 'audit', label: Text('Audit log')),
  PlSelectOption<String>(value: 'sso', label: Text('Single sign-on')),
];

class SelectIndicator extends StatefulWidget {
  const SelectIndicator({super.key});

  @override
  State<SelectIndicator> createState() => _SelectIndicatorState();
}

class _SelectIndicatorState extends State<SelectIndicator> {
  String? _plan = 'team';
  List<String> _boxed = <String>['backups', 'sso'];
  List<String> _ticked = <String>['backups', 'sso'];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.start,
        children: <Widget>[
          PlSelect<String>(
            label: const Text('radio'),
            indicator: PlSelectIndicator.radio,
            options: _plans,
            value: _plan,
            onChanged: (String? next) => setState(() => _plan = next),
          ),
          PlSelect<String>.multiple(
            label: const Text('checkbox'),
            options: _extras,
            value: _boxed,
            onChanged: (List<String> next) => setState(() => _boxed = next),
          ),
          PlSelect<String>.multiple(
            label: const Text('check'),
            indicator: PlSelectIndicator.check,
            options: _extras,
            value: _ticked,
            onChanged: (List<String> next) => setState(() => _ticked = next),
          ),
        ],
      ),
    );
  }
}
