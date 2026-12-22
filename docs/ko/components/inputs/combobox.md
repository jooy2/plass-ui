---
title: PlCombobox
order: 5
---

# PlCombobox

<p class="plass-lede">입력할 수도 있고 고를 수도 있는 field입니다. 입력한 글자가 목록을 거르고, 막지 않는 한 그 글자 자체가 값이 될 수도 있습니다.</p>

<Demo src="combobox/hero" :min-height="180" />

::: fw react

```tsx
import { PlCombobox } from 'plass-ui';

<PlCombobox
  label="Framework"
  placeholder="Search…"
  items={[
    { value: 'react', label: 'React' },
    { value: 'vue', label: 'Vue' }
  ]}
/>;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlCombobox<String>(
  label: const Text('Framework'),
  placeholder: 'Search…',
  value: framework,
  onChanged: (String? next) => setState(() => framework = next),
  options: const <PlComboboxOption<String>>[
    PlComboboxOption<String>(value: 'react', label: 'React'),
    PlComboboxOption<String>(value: 'vue', label: 'Vue'),
  ],
);
```

목록은 트리 밖으로 자기를 들어 올리므로 combobox 위에 `Overlay`가 필요합니다. navigator가 있는 `WidgetsApp`과 `MaterialApp` 둘 다 하나씩 제공합니다.

:::

## Props

<PropsTable name="PlCombobox" />

::: fw react

나머지 `<div>` 속성은 field 래퍼로 그대로 통과하지만, `id`, `aria-label`, `aria-labelledby`, `aria-describedby`는 입력창에 붙습니다. `color`는 위 표의 `color`와 겹쳐서, `defaultValue`는 DOM 속성이 아니라 값으로 쓰기 때문에, `children`은 옵션이 `items`이기 때문에 제외했습니다.

`className`은 label과 control, 그 아래 두 줄을 함께 담는 stack에 붙습니다. 그 안쪽 네 부분에 닿는 것이 `classNames`입니다: `label`, `control`(chip까지 포함한 field의 껍데기), `description`, `error`.

`onValueChange`, `onInputValueChange`, `onOpenChange`는 두 번째 인자로 Base UI의 event details를 받습니다. 타입은 `PlComboboxChangeEventDetails`입니다. `reason`에는 `'item-press'`, `'chip-remove-press'`, `'clear-press'`, `'escape-key'`처럼 무엇이 바꿨는지가 들어 있고, `cancel()`을 부르면 그 변경을 물리고 field가 원래 값을 지킵니다.

:::

::: fw flutter

combobox는 값의 타입에 대해 generic이고(`PlCombobox<String>`, `PlCombobox<Tag>`) 패키지의 다른 모든 입력과 마찬가지로 **controlled**입니다. 여러 값을 담는 것은 두 번째 생성자인 `PlCombobox.multiple`이고, `value`로 `List<T>`를 받아 `List<T>`를 보고합니다. `multiple` 플래그 하나만 둔 위젯이라면 두 가지 모양의 값을 다 들고 있어야 하고 둘 다 타입이 붙지 않습니다.

`onCreate`는 React의 `allowCustom`에 해당하고, 플래그가 아니라 콜백인 데는 React에는 없는 이유가 있습니다. 저쪽에서 값은 언제나 `string`이나 `number`라 field가 질의로부터 스스로 하나를 만들 수 있습니다. 여기서 값은 `T`이고, 그걸 만드는 법은 호출자만 압니다. 그래서 허가와 만드는 법이 같은 파라미터입니다. `PlCombobox<String>`이라면 `(String query) => query`입니다.

:::

### PlComboboxOption

<PropsTable name="PlComboboxOption" />

공유 축(`variant` `size` `color` `density` `elevation`)이 라이브러리 전체에서 무엇을 뜻하는지는 [prop 규약](../../design/prop-conventions)에 있습니다.

## PlTextField 위에 세운 것

픽셀 단위로 그렇고, [`PlSelect`](./select)의 trigger도 마찬가지입니다. 폼 안에서 셋이 구분되지 않아야 폼이 조립된 것이 아니라 설계된 것으로 보입니다. 껍데기가 셋 중 어디도 아닌 `internal/styles`에 사는 이유입니다.

다른 것은 글자가 하는 일입니다. select에서 글자는 값이고, 여기서 글자는 목록을 거르며 값이 될 수도 있습니다.

## Examples

### 고르기와 입력하기

[`PlSelect`](./select)는 닫힌 집합에서 고르는 컨트롤입니다. 이건 집합을 *검색*하는 컨트롤이고, 기본값인 `allowCustom`이 켜져 있으면 거기에 더할 수도 있는 컨트롤입니다.

입력한 글자는 목록 끝의 자기 행으로 제안됩니다. 그래서 그것을 확정하는 것은 사용자가 하는 선택이지, blur에서 사용자에게 일어나는 일이 아닙니다. 값이 정말로 닫힌 집합이면 `allowCustom`을 끄세요. 그러면 검색되는 select가 됩니다.

<Demo src="combobox/custom" :min-height="260">

::: fw react

<<< @/.vitepress/demos/combobox/custom.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/custom.dart

:::

</Demo>

### multiple

고른 값들이 field 안의 [`PlChip`](../display/chip)이 되고, 입력은 그 뒤로도 계속 필터링합니다. 이미 고른 행을 다시 취하면 그 값이 빠집니다.

::: fw react

필터링된 목록에서 행을 취하면 목록이 닫히고 입력한 글자가 비워집니다. 밑에 있는 primitive가 그렇게 동작하기 때문입니다. 아무것도 입력하지 않고 취한 행은 다음 행을 위해 목록을 열어 둡니다.

:::

::: fw flutter

행을 취할 때마다 입력한 글자가 비워지고 목록은 열린 채로 남습니다. 그래서 목록이 한 번도 닫히지 않은 채 태그 묶음이 만들어집니다.

:::

이때 field는 고정 높이를 가질 수 없습니다(chip이 줄바꿈하니까요). 그래서 패딩이 `(컨트롤 높이 − chip 높이) / 2`가 되고, 한 줄짜리 combobox는 옆의 field와 정확히 같은 높이가 됩니다.

<Demo src="combobox/multiple" :min-height="180">

::: fw react

<<< @/.vitepress/demos/combobox/multiple.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/multiple.dart

:::

</Demo>

### filter · autoHighlight

서버가 이미 검색한 목록에는 label에 질의가 들어 있지 않은 행이 섞일 수 있습니다. 영어 이름으로 찾았지만 그 나라 말로 적힌 도시가 그렇습니다. 기본 필터는 이런 행을 다시 숨깁니다. 모든 행을 받은 그대로 보여 주려면 <Fw react="filter={null}" flutter="filter: (_, _) => true" code /> 형태로 넘기고, 질의가 남길 행을 직접 정하려면 함수를 넘깁니다.

기본값에서는 질의가 바뀔 때 첫 행에 불이 들어옵니다. 그 순간 목록이 아직 비어 있었다면 행이 도착할 때 그중 첫 행에 불이 들어오고, <kbd>Enter</kbd>가 그 행을 취합니다. <Fw react='autoHighlight="always"' flutter="PlComboboxHighlight.always" code />는 그에 더해, 아무것도 입력하지 않고 목록을 열 때처럼 열린 목록에 행이 있는데 켜진 행이 없을 때마다 첫 행에 불을 켭니다.

고른 값은 마지막으로 목록에 있었을 때의 label을 기억합니다. 그래서 다음 질의의 결과에 그 값이 없어도 chip이나 단일 field의 글자는 값이 아니라 label로 보입니다.

::: fw flutter

여기서 `filter`는 함수이고 따로 `null`을 받지 않습니다. Dart에서는 넘기지 않은 파라미터와 `null`을 넘긴 파라미터가 같기 때문입니다. `autoHighlight`는 `none`, `query`, `always` 중 하나인 `PlComboboxHighlight`입니다. Dart에는 `boolean | 'always'`를 담을 union 타입이 없습니다.

:::

<Demo src="combobox/search" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/search.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/search.dart

:::

</Demo>

### content

option의 `content`는 행에서 label 자리에 그려집니다. 사진이나 glyph, 덧붙는 글자 같은 것입니다. 필터가 읽고, 행을 취한 뒤 입력창에 들어가고, chip에 적히는 것은 여전히 label입니다.

스크린 리더는 content의 글자를 행의 이름으로 읽습니다. 그러니 label의 단어를 그 안에 넣고, 그 단어를 되풀이할 뿐인 그림은 숨겨야 합니다.

<Demo src="combobox/content" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/content.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/content.dart

:::

</Demo>

### size

다른 모든 컨트롤과 같은 높이 사다리입니다. `multiple`에서는 위의 이유로 그 숫자가 높이가 아니라 최소 높이가 됩니다.

<Demo src="combobox/sizes" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/sizes.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/sizes.dart

:::

</Demo>

### readOnly · disabled · error

`error`는 combobox를 invalid로도 만들고, 그러면 색 계열 전체가 `danger`로 옮겨 갑니다. 테두리와 ring과 caret과 메시지가 함께 넘어갑니다. `invalid`는 메시지 없이 같은 일을 합니다.

`readOnly` combobox는 값과 포커스를 유지하되 입력을 받지 않고, chip의 ×도 사라집니다. 목록은 여전히 열려서 훑어볼 수 있지만, 거기서 행을 골라도 아무것도 바뀌지 않습니다. `disabled`는 포커스 순서에서 빠집니다.

옵션 하나만 `disabled`일 수도 있습니다. 그래도 목록에 남습니다. 고를 수 없다고 사라지는 옵션은 독자가 찾아 헤매게 되는 옵션입니다.

<Demo src="combobox/states" :min-height="300">

::: fw react

<<< @/.vitepress/demos/combobox/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/combobox/states.dart

:::

</Demo>

### Controlled

`value`를 `onValueChange`와 함께 주세요. 값은 `string`이나 `number`이고(`multiple`이면 그 배열입니다) 절대 객체가 아닙니다. combobox는 form 컨트롤이고, 그 값은 form이 보내는 것입니다. 식별자를 여기 두고 객체는 반대편에서 찾으세요.

## Accessibility

::: fw react

- Base UI가 `combobox`/`listbox` 쌍을 렌더링하고 `aria-expanded`와 `aria-activedescendant`를 맞춰 두며, 필터링과 collator도 소유합니다.
- `label` `description` `error`는 Base UI의 Field가 입력창과 엮어 주므로 `htmlFor`가 필요 없습니다. 보이는 `label`이 없다면 `aria-label`을 주세요. 보이는 `label`이 있어도 `aria-label`이 그 자리를 대신해 입력창의 이름이 되고, `aria-labelledby`는 그 둘보다 앞섭니다.
- `aria-label`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 combobox를 찾을 수 있습니다.
- 키보드는 primitive의 것입니다. <kbd>↑</kbd> <kbd>↓</kbd>로 목록을 움직이고, <kbd>Enter</kbd>로 강조된 행을 취하고, <kbd>Esc</kbd>로 닫습니다. `multiple`에서는 <kbd>←</kbd> <kbd>→</kbd>가 chip 사이를 걷고 <kbd>Backspace</kbd>가 하나를 지웁니다.
- 켜진 행이 없으면 <kbd>Enter</kbd>는 목록을 닫고, field를 담은 form이 제출되게 둡니다. 행이 하나도 없는 목록에서는, 아직 행을 기다리는 중이든 일치하는 것이 없든 아무것도 하지 않습니다. 목록은 열린 채로, 질의는 입력창에 그대로 남고, form도 제출되지 않습니다.
- 목록이 닫혀 있을 때 <kbd>Esc</kbd>는 값을 그대로 두고 field를 담은 modal 같은 곳으로 넘어갑니다. `clearOnEscape`를 켜면 대신 값이 있는 field를 비웁니다. 값 하나를 담는 field는 글자를 다 지우면 값도 비워집니다.
- 입력하는 동안 첫 일치 항목에 불이 들어와서, 화살표 없이 <kbd>Enter</kbd>만으로 확정됩니다. "이걸 추가" 행이 키보드로 닿을 수 있는 이유도 이것입니다. 목록에 없는 값은 유일한 일치 항목이기 때문입니다. 질의가 바뀐 뒤에 도착한 행도 그중 첫 행에 불이 들어옵니다. `autoHighlight="always"`는 그에 더해 행이 있는데 켜진 행이 없을 때마다 첫 행에 불을 켜고, `autoHighlight={false}`는 어느 행에도 켜지 않습니다.
- "이걸 추가" 행은 키 처리의 특수 케이스가 아니라 **진짜 option**입니다. 클릭도, <kbd>Enter</kbd>도, 화살표도 다른 모든 행과 똑같은 방식으로 닿습니다.
- 행은 `:hover`가 아니라 `data-highlighted`로 켜집니다. 포인터와 화살표가 같은 행을 밝힙니다.
- chip의 ×는 자기 chip의 이름을 답니다. `Remove`가 아니라 `Remove Seoul`. 똑같은 버튼 여섯 개를 읽어 주는 스크린리더는 아무것도 말해 주지 않은 것과 같습니다. ×로 chip을 지우면 포커스가 입력창으로 옮겨 갑니다.
- 지우기 ×는 글자 크기로 그려지지만, 둘레의 24px 정사각형 안 어디를 눌러도 ×가 눌립니다. WCAG 2.5.8이 요구하는 최소 target 크기입니다. chevron은 그려진 크기 그대로이고, 입력창을 눌러도 목록이 열립니다.
- `name`이 있으면 Base UI가 hidden input을 렌더링해 값이 네이티브 form 제출에 포함됩니다.
- 팝업은 `<body>` 끝으로 portal되고 positioner가 `.plass-portal`을 답니다. CSS 리셋을 subtree에 한정한 호스트가 같은 리셋을 걸 수 있는 자리입니다.

:::

::: fw flutter

- field는 목록이 열려 있는지 말해 주는 text field로 읽힙니다. 각 행은 서로 배타적인 묶음 중 하나로, 취해졌는지 여부와 함께 읽힙니다.
- `semanticLabel`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 combobox를 찾을 수 있습니다.
- **키는 field에 머뭅니다.** 포커스도 그렇습니다. <kbd>↑</kbd> <kbd>↓</kbd>가 강조를 옮기고, <kbd>Enter</kbd>가 강조된 행을 취하거나 강조된 행이 없으면 목록을 닫되 행이 하나도 없는 목록은 질의와 함께 열어 두고, <kbd>Escape</kbd>나 시스템 뒤로 가기가 아무것도 취하지 않고 닫습니다. 목록은 field의 목록이지 두 번째로 머물 자리가 아닙니다.
- 리모컨 D-pad인 `NavigationMode.directional`에서는 닫힌 목록이 <kbd>↑</kbd>나 <kbd>↓</kbd>로 열리지 않습니다. 거기서 방향키는 그 방향의 다음 컨트롤로 포커스를 옮기고, 목록은 <kbd>Enter</kbd>나 리모컨의 Select로 엽니다. 열린 목록은 방향키를 그대로 씁니다.
- 목록이 닫혀 있을 때 <kbd>Escape</kbd>는 값을 그대로 두고 field를 담은 modal 같은 곳으로 넘어갑니다. `clearOnEscape`를 켜면 대신 값이 있는 field를 비웁니다. 값 하나를 담는 field는 글자를 다 지우면 값도 비워집니다.
- 질의가 바뀔 때마다 첫 일치 항목에 불이 들어와서, 화살표 없이 <kbd>Enter</kbd>만으로 확정됩니다. 생성 행이 키보드로 닿을 수 있는 이유도 이것입니다. 텍스트를 모두 지우면 불은 있던 자리에 그대로 남고, `multiple`에서는 목록에서 가장 위에 있는 선택된 행으로 옮겨 갑니다. 질의가 바뀐 뒤에 도착한 선택지도 그중 첫 행에 불이 들어옵니다. `PlComboboxHighlight.always`는 그에 더해 행이 있는데 켜진 행이 없을 때마다 첫 행에 불을 켜고, `PlComboboxHighlight.none`은 어느 행에도 켜지 않습니다.
- 강조는 행마다의 hover 상태가 아니라 숫자 하나입니다. 그래서 포인터와 화살표가 같은 행을 밝힙니다. 포인터는 행 위로 움직여야 그 행을 밝히므로, 화살표가 목록을 스크롤해 멈춰 있는 포인터 밑으로 다른 행이 와도 불은 화살표가 고른 행에 남습니다. 포인터가 행을 벗어나면 그 행의 불은 꺼집니다.
- 목록은 선택된 행에, `multiple`에서는 목록에서 가장 위에 있는 선택된 행에 불이 들어온 채로 열리고, 방금 취했거나 다시 뺀 행은 계속 켜져 있습니다. 선택된 것이 없으면 <kbd>↓</kbd>로 열 때는 취할 수 있는 첫 행에, <kbd>↑</kbd>로 열 때는 취할 수 있는 마지막 행에 불이 들어오고, 눌러서 열 때는 어느 행에도 들어오지 않습니다.
- 취할 수 없는 행도 목록에 남고, 사용할 수 없다고 읽힙니다. 강조는 다른 행처럼 그 행에서도 멈추고, 거기서 <kbd>Enter</kbd>를 눌러도 아무것도 취하지 않습니다.
- chip의 ×는 자기 chip의 이름을 답니다. ×로 chip을 지우면 포커스가 field로 옮겨 갑니다.
- `multiple`에서 chip과 그 ×는 Base UI처럼 Tab 순서에서 빠집니다. 글자의 맨 앞에서 <kbd>←</kbd>를 누르면 마지막 chip으로 가고, 줄을 따라가는 화살표가 chip 사이를 오가다가 양 끝을 넘으면 글자로 돌아가며, chip에서 <kbd>Backspace</kbd>나 <kbd>Delete</kbd>를 누르면 그 chip을 지우고 그 자리의 chip으로 옮겨 갑니다. 빈 field에서 <kbd>Backspace</kbd>를 누르면 마지막 chip이 지워집니다. chip마다 field가 비활성인지 읽기 전용인지 말합니다.
- 지우기 ×는 글자 크기로 그려지지만, 둘레의 24px 정사각형 안 어디를 눌러도 ×가 눌립니다. WCAG 2.5.8이 요구하는 최소 target 크기입니다. chevron은 그려진 크기 그대로이고, field를 눌러도 목록이 열립니다.
- 목록이 닫히거나 포커스가 떠날 때 아무것도 확정되지 않습니다. 질의는 값으로 되돌아가서 목록이 다시 모든 행으로 열리고, 목록에 없는 값은 오직 그 행을 취해야만 값이 됩니다.
- `NavigationMode.directional`에서는 캐럿이 글자의 처음이나 끝에 있을 때 <kbd>←</kbd>와 <kbd>→</kbd>가 field를 떠납니다.

:::

## React 빌드와 다른 점

| React | Flutter | 이유 |
| --- | --- | --- |
| `items` | `options` | 패키지의 나머지가 선택지 목록을 부르는 이름입니다. |
| 값이 `string \| number` | generic `T` | 여기서는 제출되는 것이 없으므로 값이 그 물건 자체일 수 있고, 타입 검사기가 지켜 줍니다. |
| prop으로서의 `multiple` | 두 번째 생성자 `PlCombobox.multiple` | 플래그 하나짜리 위젯은 두 모양의 값을 다 들고 있어야 하고 둘 다 타입이 붙지 않습니다. |
| `allowCustom` (기본이 켜진 `boolean`) | `onCreate` (`T Function(String)`) | field는 질의로부터 `T`를 만들 수 없습니다. 허가와 만드는 법이 같은 파라미터입니다. |
| `filter={null}` | `filter: (_, _) => true` | Dart에서는 넘기지 않은 파라미터와 `null`을 넘긴 파라미터가 같습니다. |
| `boolean \| 'always'`인 `autoHighlight` | `PlComboboxHighlight`인 `autoHighlight` | Dart에는 union 타입이 없습니다. |
| `ReactNode` label, Base UI collator 기반 필터 | `Widget`, 대소문자 접은 `contains` 필터 | label이 여전히 `String`인 것은 같은 이유입니다. 필터가 그것을 읽고, field에 써 넣습니다. |
| hidden input, `name`, `required` | — | 참여할 네이티브 form 제출이 없습니다. |
| 앞쪽 장식이 입력보다 먼저 읽힘 | 장식이 field 다음에 읽힘 | field는 이름과 글자, 그리고 장식이 놓인 껍데기까지 담은 노드 하나라서 스크린 리더가 한 번에 field에 닿습니다. 그 안의 장식은 이 노드의 자식이고, Flutter는 노드를 자식보다 먼저 읽습니다. |
| `aria-label` | `semanticLabel` | Flutter의 이름입니다. |
| `className`, `style`, 네이티브 속성 | — | 통과시킬 class 목록도 style 속성도 없습니다. |
| `onValueChange`, `onInputValueChange`, `onOpenChange`의 두 번째 인자인 event details | — | Base UI가 주는 것이고, Flutter field는 Base UI 위에 만들어지지 않았습니다. 콜백은 평범한 `ValueChanged`입니다. |
