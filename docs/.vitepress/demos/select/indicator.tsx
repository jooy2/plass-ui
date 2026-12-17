import { PlSelect } from 'plass-ui';

const plans = [
  { value: 'starter', label: 'Starter' },
  { value: 'team', label: 'Team' },
  { value: 'enterprise', label: 'Enterprise' }
];

const extras = [
  { value: 'backups', label: 'Backups' },
  { value: 'audit', label: 'Audit log' },
  { value: 'sso', label: 'Single sign-on' }
];

export default function SelectIndicator() {
  return (
    <div className="flex flex-wrap items-start gap-3">
      <PlSelect label="radio" items={plans} defaultValue="team" indicator="radio" />
      <PlSelect multiple label="checkbox" items={extras} defaultValue={['backups', 'sso']} />
      <PlSelect
        multiple
        label="check"
        items={extras}
        defaultValue={['backups', 'sso']}
        indicator="check"
      />
    </div>
  );
}
