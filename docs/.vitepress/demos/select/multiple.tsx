import { useState } from 'react';
import { PlSelect, type PlSelectValue } from 'plass-ui';

const items = [
  { value: 'seoul', label: 'Seoul' },
  { value: 'lisbon', label: 'Lisbon' },
  { value: 'quito', label: 'Quito' },
  { value: 'reykjavik', label: 'Reykjavík' },
  { value: 'montevideo', label: 'Montevideo' }
];

export default function SelectMultiple() {
  const [cities, setCities] = useState<PlSelectValue[]>(['lisbon', 'seoul']);

  return (
    <div className="flex flex-wrap items-end gap-3">
      <PlSelect
        multiple
        label="Cities"
        placeholder="Pick a few"
        items={items}
        value={cities}
        onValueChange={setCities}
      />
      <p className="text-xs text-(--plass-muted-fg)">value: [{cities.join(', ')}]</p>
    </div>
  );
}
