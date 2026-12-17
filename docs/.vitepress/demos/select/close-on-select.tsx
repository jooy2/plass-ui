import { PlSelect } from 'plass-ui';

const toppings = [
  { value: 'basil', label: 'Basil' },
  { value: 'olives', label: 'Olives' },
  { value: 'mushrooms', label: 'Mushrooms' },
  { value: 'peppers', label: 'Peppers' }
];

const sizes = [
  { value: 'small', label: 'Small' },
  { value: 'medium', label: 'Medium' },
  { value: 'large', label: 'Large' }
];

export default function SelectCloseOnSelect() {
  return (
    <div className="flex flex-wrap items-start gap-3">
      <PlSelect
        multiple
        closeOnSelect
        label="Closes on each pick"
        items={toppings}
        defaultValue={[]}
      />
      <PlSelect
        closeOnSelect={false}
        label="Stays open"
        items={sizes}
        defaultValue="medium"
        indicator="radio"
      />
    </div>
  );
}
