---
title: PlSelect
order: 4
---

# PlSelect

<p class="plass-lede">여러 값 중 하나를 고르고, <code>multiple</code>이면 여러 개를 고릅니다. trigger는 chevron을 단 <code>PlTextField</code>의 껍데기 그대로라, 같은 form 안의 select와 field가 하나의 물건으로 읽힙니다.</p>

<Demo src="select/hero" :min-height="180" />

::: fw react

```tsx
import { PlSelect } from 'plass-ui';

<PlSelect
  label="City"
  placeholder="Pick a city"
  items={[
    { value: 'seoul', label: 'Seoul' },
    { value: 'lisbon', label: 'Lisbon' }
  ]}
/>;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlSelect<String>(
  label: const Text('City'),
  placeholder: const Text('Pick a city'),
  value: city,
  onChanged: (String? next) => setState(() => city = next),
  options: const <PlSelectOption<String>>[
    PlSelectOption<String>(value: 'seoul', label: Text('Seoul')),
    PlSelectOption<String>(value: 'lisbon', label: Text('Lisbon')),
  ],
);
```

목록은 자기를 트리 밖으로 들어 올리므로 select 위쪽에 `Overlay`가 필요합니다. navigator가 있는 `WidgetsApp`과 `MaterialApp`이 둘 다 제공합니다.

:::

## Props

<PropsTable name="PlSelect" />

::: fw react

네이티브 `<div>` 속성은 field wrapper로 그대로 전달되지만, `id`, `aria-label`, `aria-labelledby`, `aria-describedby`는 trigger에 붙습니다. `color`는 위 표의 `color`와 충돌해서, `defaultValue`는 DOM 속성이 아니라 값으로 쓰기 때문에, `children`은 옵션이 `items`이기 때문에 제외됩니다.

`className`은 label과 control, 그 아래 두 줄을 함께 담는 stack에 붙습니다. 그 안쪽 네 부분에 닿는 것이 `classNames`입니다: `label`, `control`(트리거), `description`, `error`.

:::

::: fw flutter

select는 값 타입에 대해 제네릭입니다(`PlSelect<String>`, `PlSelect<Currency>`). 그래서 `value`와 `onChanged`가 관습이 아니라 타입으로 지켜지며, 패키지의 다른 입력들과 마찬가지로 **controlled**입니다.

그 제네릭이 React 빌드의 조언과 갈리는 유일한 지점입니다. 거기서 값이 일부러 `string`이나 `number`인 이유는 그것이 form이 제출하는 것이기 때문인데, 여기서는 제출되는 것이 없으니 값이 그 대상 자체일 수 있고 타입 검사기가 그것을 지켜 줍니다.

:::

### PlSelectOption

<PropsTable name="PlSelectOption" />

라이브러리 전체에서 공유 축(`variant` `size` `color` `density` `elevation`)이 뜻하는 바는 [prop 규칙](../../design/prop-conventions)에 있습니다.

## Examples

### variant

`PlTextField`가 입는 것과 똑같은 세 재질을, 똑같은 껍데기 위에서 씁니다. `solid`는 색 유리판이 아니라 **우물**(가장 불투명한 유리에 안쪽으로 떨어지는 그림자)입니다. 그러데이션 위에서 읽어야 하는 값은 결국 그러데이션 위에서 읽어야 하는 값이기 때문입니다.

<Demo src="select/variants" :min-height="140">

::: fw react

<<< @/.vitepress/demos/select/variants.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/variants.dart

:::

</Demo>

### size

다른 모든 컨트롤과 같은 높이 사다리를 씁니다. trigger를 field의 껍데기 위에 그리는 이유가 바로 이것입니다. select만 주변 field와 높이나 모서리, 재질이 다른 form은 설계된 것이 아니라 조립된 것처럼 보입니다.

<Demo src="select/sizes" :min-height="220">

::: fw react

<<< @/.vitepress/demos/select/sizes.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/sizes.dart

:::

</Demo>

### readOnly · disabled · error

`error`는 select를 invalid로도 만들고, 그러면 색 계열 전체가 `danger`를 가리킵니다. 테두리, ring, 메시지가 함께 넘어갑니다. `invalid`는 메시지 없이 같은 일을 합니다. 외부 form 라이브러리가 유효성을 쥐고 있을 때 쓰세요.

`readOnly`인 select는 값과 focus를 유지하지만 열리지 않습니다. `disabled`인 것은 포커스 순서에서 빠집니다.

옵션 하나만 `disabled`로 둘 수도 있습니다. 그래도 목록에는 남습니다. 고를 수 없다고 사라지는 옵션은 읽는 사람이 계속 찾게 되는 옵션입니다.

<Demo src="select/states" :min-height="200">

::: fw react

<<< @/.vitepress/demos/select/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/states.dart

:::

</Demo>

### Controlled

::: fw react

`value`와 `onValueChange`를 함께 넘기세요. 값은 언제나 `string`이나 `number`이고 객체가 아닙니다. select는 form 컨트롤이고, 그 값은 form이 제출하는 것입니다. 식별자만 여기 두고 객체는 반대쪽에서 찾으세요.

:::

::: fw flutter

여기서는 이것이 유일한 방식입니다. `value`와 `onChanged`이고, 값은 `T`입니다. enum이든, id든, 객체 자체든. `null`은 아무것도 고르지 않은 select입니다.

:::

<Demo src="select/controlled" :min-height="160">

::: fw react

<<< @/.vitepress/demos/select/controlled.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/controlled.dart

:::

</Demo>

### multiple

`multiple`을 켜면 select가 값 여러 개를 담습니다. 행을 누르면 그 값이 더해지거나 빠지고, 목록은 다음 선택을 위해 열린 채로 남습니다. trigger는 고른 라벨을 고른 순서대로 쉼표로 이어 쓰고, 가장 긴 라벨 하나의 너비를 넘어 커지는 대신 말줄임표로 자릅니다. 어떤 옵션에도 없는 값은 집합에 남지만 trigger에는 쓰이지 않습니다.

::: fw react

`value`, `defaultValue`, `onValueChange`가 배열을 쓰고, 타입 검사기가 이를 지켜 줍니다. `multiple`에 값 하나를 넘기면 타입 오류입니다. `null`은 빈 배열로 읽습니다. `name`을 주면 고른 값마다 form 항목이 하나씩 생기고, `required`는 값이 하나 이상인지 봅니다.

:::

::: fw flutter

여러 값을 담는 select는 `PlSelect.multiple`이라는 별도 생성자입니다. Dart에는 플래그에 따라 바뀌는 타입이 없기 때문입니다. 이름은 그대로 `value`와 `onChanged`이고, 타입은 `List<T>`와 `ValueChanged<List<T>>`입니다.

:::

<Demo src="select/multiple" :min-height="160">

::: fw react

<<< @/.vitepress/demos/select/multiple.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/multiple.dart

:::

</Demo>

### indicator

행이 골라졌음을 보여 주는 방식입니다. 단일 select의 기본값인 `check`는 고른 행에 체크 표시를 하고 그 라벨을 강조색으로 씁니다. `multiple`의 기본값인 `checkbox`는 모든 행에 라이브러리의 checkbox를 그리고, `radio`는 radio를 그립니다. 둘 다 체크 표시가 쓰던 여백에 놓이므로 방식을 바꿔도 라벨은 제자리에 있고, 행의 글자도 그대로 둡니다. 어느 행이 골라졌는지는 컨트롤이 말합니다.

checkbox는 "이 중 아무거나", radio는 "이 중 하나"라는 뜻입니다. 그래서 단일 select의 checkbox와 multiple의 radio는 막힙니다. React에서는 타입 검사기가, Flutter에서는 assert가 막습니다. 그래도 통과한 값은 모드에 맞는 컨트롤로 그려집니다.

<Demo src="select/indicator" :min-height="160">

::: fw react

<<< @/.vitepress/demos/select/indicator.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/indicator.dart

:::

</Demo>

### closeOnSelect

행을 고르면 목록을 닫을지 정합니다. 단일 select에서는 켜져 있고 `multiple`에서는 꺼져 있습니다. multiple에서 켜면 고를 때마다 목록이 닫히고 focus가 trigger로 돌아갑니다. 단일 select에서 끄면 목록이 열린 채로 선택만 옮겨 가고, 이미 고른 행을 다시 눌러도 선택은 그대로입니다. Escape, 바깥 클릭, trigger 클릭, focus가 떠나는 것은 어느 쪽이든 목록을 닫습니다.

::: fw react

`onOpenChange`는 목록이 열리고 닫힐 때마다 호출되고, 목록을 열어 둔 채 끝난 클릭은 닫힘으로 알리지 않습니다. 목록 상태를 직접 쥐려면 `open`도 함께 주고, 열린 채로 시작하려면 `defaultOpen`을 주세요. 읽기 전용 select는 `open`이 무엇이든 열리지 않습니다.

:::

::: fw flutter

`onOpenChanged`는 목록이 열리고 닫힐 때마다 호출되고, 목록을 열어 둔 채 끝난 누르기는 닫힘으로 알리지 않습니다. 목록 상태를 직접 쥐려면 `open`도 함께 주세요. 읽기 전용 select는 `open`이 무엇이든 열리지 않습니다. `open`으로 연 목록도 누르기로 연 목록처럼 골라진 행에서 열리고, focus는 trigger로 갑니다.

:::

<Demo src="select/close-on-select" :min-height="160">

::: fw react

<<< @/.vitepress/demos/select/close-on-select.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/close_on_select.dart

:::

</Demo>

### startIcon

옆의 값보다 1.2배로 그려져 그 크기를 따라갑니다. `endIcon`은 없습니다. trigger의 끝자리는 chevron의 것입니다.

<Demo src="select/icons" :min-height="160">

::: fw react

<<< @/.vitepress/demos/select/icons.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/select/icons.dart

:::

</Demo>

## Accessibility

::: fw react

- Base UI가 `role="combobox"` trigger와 진짜 `option` 행이 붙은 `listbox` 팝업을 렌더링하고, `aria-expanded`와 `aria-activedescendant`를 맞춰 주며, 목록이 열려 있는 동안 focus를 가둡니다.
- `label`, `description`, `error`는 Base UI의 Field가 trigger에 엮어 주므로 `htmlFor`가 필요 없습니다. 툴바 안의 select처럼 보이는 `label`이 없다면 `aria-label`을 주세요. 보이는 `label`이 있어도 `aria-label`이 그 자리를 대신해 trigger의 이름이 되고, `aria-labelledby`는 그 둘보다 앞섭니다.
- `aria-label`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 select를 찾을 수 있습니다.
- 키보드는 primitive의 것입니다. <kbd>↑</kbd> <kbd>↓</kbd> <kbd>Home</kbd> <kbd>End</kbd>로 이동하고, 글자를 치면 prefix로 건너뛰며, <kbd>Enter</kbd>로 고르고 <kbd>Esc</kbd>로 닫습니다. `multiple`에서는 <kbd>Enter</kbd>와 <kbd>Space</kbd>가 하이라이트된 행을 더하거나 뺍니다. 닫힌 trigger에서 글자를 쳐서 고르는 것은 단일 select만 합니다. 닫힌 multiple select는 이를 무시합니다. 거기서 추측으로 고르면 보이지 않는 곳에서 집합이 바뀌기 때문입니다.
- `multiple`이면 listbox에 `aria-multiselectable="true"`가 붙습니다. 두 모드 모두 모든 option에 `aria-selected`가 있어서, 스크린 리더가 행마다 골라졌는지 읽습니다. 행 안의 상자와 고리는 `aria-hidden`이고 자체 role도 focus도 없습니다. 컨트롤은 option이고, 그 안에 checkbox를 또 두면 두 번 읽힙니다.
- 강제 색상 모드에서 상자와 고리는 시스템 색으로 그려지고, radio의 점은 채움과 함께 사라지지 않고 행의 글자색을 유지합니다.
- 행은 `:hover`가 아니라 `data-highlighted`에서 밝아집니다. 포인터와 방향키가 같은 행을 비춥니다.
- `name`을 주면 Base UI가 hidden input을 렌더링해서 값이 네이티브 form 제출에 포함됩니다.
- trigger는 보여 줄 수 있는 가장 긴 라벨의 너비로 벌어져 있습니다. 짧은 옵션을 골랐다고 방금 고른 포인터 아래에서 필드가 줄어들지 않습니다. 이 샘플들은 `aria-hidden`이고 생성 콘텐츠로 그려지므로, 읽히지도 않고 페이지 내 검색에 걸리지도 않습니다. 요소로 된 라벨은 텍스트만으로 너비를 잽니다. 그 안의 그림은 너비를 재려고 불러오지 않으며, 그 옵션을 고르면 trigger가 그림 너비만큼 넓어질 수 있습니다. `multiple`에서 이어 쓴 라벨들은 이 너비 계산에 들어가지 않습니다. 샘플이 정한 너비를 채우고, 넘치면 말줄임표로 잘립니다.
- 팝업은 `<body>` 끝으로 portal되고, positioner에 `.plass-portal`이 붙습니다. reset을 subtree에 한정해 둔 호스트가 같은 reset을 걸 수 있는 자리입니다.

:::

::: fw flutter

- trigger는 필드의 `label`을 이름으로 하는 버튼으로 읽히고, 골라진 것은 값으로, 목록이 열려 있는지도 함께 읽힙니다. `label`이 `Text`면 그 글자가 알아서 이름이 되고, 옆에서 한 번 더 읽히지 않습니다. 다른 위젯으로 만든 label에는 `semanticLabel`이 필요합니다. 단일 select의 각 행은 서로 배타적인 묶음의 하나로, 골라졌는지 아닌지와 함께 읽힙니다. `PlSelect.multiple`의 행은 저마다 따로 골라지고, trigger의 값은 고른 라벨을 쉼표로 이은 것입니다. 행 안의 상자와 고리는 그 상태를 그린 그림일 뿐이라 semantics에서 빠집니다.
- `semanticLabel`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 select를 찾을 수 있습니다.
- **키는 trigger에 남고**, focus도 그렇습니다. <kbd>↑</kbd> <kbd>↓</kbd>가 하이라이트를 옮기고, <kbd>Home</kbd>과 <kbd>End</kbd>가 양 끝으로 가며, <kbd>Enter</kbd>가 하이라이트된 행을 고르고 <kbd>Escape</kbd>나 시스템 뒤로 가기는 고르지 않고 닫습니다. 열린 `PlSelect.multiple`에서는 <kbd>Enter</kbd>와 <kbd>Space</kbd>가 모두 하이라이트된 행을 더하거나 뺍니다. 목록은 trigger의 목록이지 따로 가 있어야 할 두 번째 장소가 아닙니다.
- 리모컨 D-pad인 `NavigationMode.directional`에서는 닫힌 select가 <kbd>↑</kbd>나 <kbd>↓</kbd>로 열리지 않습니다. 거기서 방향키는 포커스를 다음 컨트롤로 옮기고, 목록은 <kbd>Enter</kbd>나 리모컨의 Select로 엽니다. 열린 목록은 방향키를 그대로 씁니다.
- 하이라이트는 행마다의 hover 상태가 아니라 숫자 하나입니다. 포인터와 방향키가 같은 행을 비추게 하는 것이 그것입니다. 포인터는 행 위로 움직여야 그 행을 비추므로, 방향키가 목록을 스크롤해 멈춰 있는 포인터 밑으로 다른 행이 와도 하이라이트는 방향키가 고른 행에 남습니다.
- 고를 수 없는 행도 목록에 남고, 사용할 수 없다고 읽힙니다. 고를 수 없다고 사라지는 옵션은 읽는 사람이 계속 찾게 되는 옵션입니다.
- trigger는 말할 수 있는 가장 긴 라벨의 너비로 벌어져 있습니다. 그 샘플들은 배치되되 그려지지 않고 semantics에서도 제외되므로, 읽히는 것이 늘지 않습니다. 평범한 `Text`가 아닌 라벨은 그 안의 글자만으로 너비를 잽니다. 그 안의 그림은 너비를 재려고 만들지 않으며, 그 옵션을 고르면 trigger가 그림 너비만큼 넓어질 수 있습니다.
- 목록을 열면 focus가 trigger로 갑니다. 목록의 키가 거기 묶여 있기 때문입니다. 아무 데도 focus가 없는 열린 select는 방향키가 닿을 수 없는 목록입니다.

:::

::: fw flutter

## React 빌드와 다른 점

| React | Flutter | 이유 |
| --- | --- | --- |
| `items` | `options` | 선택지 목록에 대해 패키지의 나머지가 쓰는 단어입니다. radio group의 것도 `options`입니다. |
| `string \| number` 값 | 제네릭 `T` | 여기서는 제출되는 것이 없으니 값이 그 대상 자체일 수 있고, 타입 검사기가 지켜 줍니다. |
| `value` / `defaultValue` / `onValueChange` | `value` / `onChanged` | Flutter의 컨트롤은 controlled이고, 콜백 이름도 Flutter의 것입니다. |
| `open` / `defaultOpen` / `onOpenChange` | `open` / `onOpenChanged` | `open`을 생략하면 select가 스스로 쥐므로 기본값을 따로 받지 않습니다. `onOpenChanged`는 콜백의 Flutter식 이름입니다. |
| `multiple` | `PlSelect.multiple` | Dart에는 플래그에 따라 바뀌는 타입이 없어서, 여러 값을 담는 select는 생성자가 따로 있습니다. 이름은 그대로 `value`와 `onChanged`입니다. |
| 글자를 쳐서 prefix로 건너뛰기 | — | typeahead에는 모든 라벨의 글자가 필요한데, 여기서 라벨은 위젯입니다. 긴 목록에는 추측 대신 위에 놓인 검색 field가 낫습니다. |
| focus가 팝업으로 이동 | focus는 trigger에 남음 | 목록은 trigger의 목록입니다. 시작한 자리에 focus를 두는 것이, 닫을 때 되돌릴 것이 없게 만드는 방법이기도 합니다. |
| hidden input, `name`, `required` | — | 함께 제출될 네이티브 form이 없습니다. |
| `id` | — | 여기서는 무엇도 id로 다른 것을 가리키지 않습니다. 라벨과 메시지는 컴포넌트의 일부입니다. |
| `role="combobox"`, `aria-activedescendant` | 펼쳐짐이 표시된 버튼과, 배타적 묶음의 행들 | Flutter는 상태를 노드 자체에 적습니다. 가리킬 id가 없습니다. |
| `aria-label` | `semanticLabel` | Flutter의 이름입니다. |
| `className`, `style`, 네이티브 속성 | — | 전달할 클래스 목록도 style 속성도 없습니다. |

:::
