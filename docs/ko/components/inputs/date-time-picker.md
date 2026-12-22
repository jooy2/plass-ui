---
title: PlDateTimePicker
order: 15
---

# PlDateTimePicker

<p class="plass-lede">한 팝업 안의 날짜와 시각입니다. 시계가 자란 date picker도, 달력이 자란 time picker도 아닙니다. 두 패널의 높이가 같은 것은 의도된 것입니다.</p>

<Demo src="date-time-picker/hero" :min-height="200" />

::: fw react

```tsx
import { PlDateTimePicker } from 'plass-ui';

<PlDateTimePicker label="Starts" placeholder="Pick a moment" minDate={new Date()} />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlDateTimePicker(
  label: const Text('Starts'),
  minDate: DateTime.now(),
  value: starts,
  onChanged: (DateTime? next) => setState(() => starts = next),
);
```

패널들은 트리 밖으로 자기를 들어 올리므로 picker 위에 `Overlay`가 필요합니다.

:::

## Props

<PropsTable name="PlDateTimePicker" />

::: fw react

나머지 `<div>` 속성은 field 래퍼로 그대로 통과하지만, `id`, `aria-label`, `aria-labelledby`, `aria-describedby`는 trigger에 붙습니다. `color`는 위 표의 `color`와 겹쳐서, `defaultValue`는 DOM 속성이 아니라 값으로 쓰기 때문에, `children`은 패널들이 곧 컴포넌트이기 때문에 제외했습니다.

`className`은 label과 control, 그 아래 두 줄을 함께 담는 stack에 붙습니다. 그 안쪽 네 부분에 닿는 것이 `classNames`입니다: `label`, `control`(트리거), `description`, `error`.

:::

::: fw flutter

picker는 **controlled**입니다. `value`와 `onChanged`를 함께 주고, `null`은 아무것도 고르지 않은 picker입니다.

:::

달력은 [`PlDatePicker`](./date-picker)의 것이고 열들은 [`PlTimePicker`](./time-picker)의 것이며, 둘 다 그대로입니다. 그 두 페이지가 단어와 헤더와 열과 날짜 라이브러리의 부재에 대해 말한 것이 여기서도 성립합니다.

## 하나의 팝업

달력의 그리드는 헤더까지 세어 일곱 줄입니다. 시계의 열들은 같은 칸 일곱 개입니다. 정확히 그 이유로 둘은 같은 칸 사다리를 읽고, 그래서 팝업은 크기가 다른 두 덩어리를 붙여 놓은 것이 아니라 사각형 하나입니다. 달력을 월 뷰나 연 뷰로 바꿔도 그대로입니다.

## 경계

`minDate`와 `maxDate`를 **전체 정밀도로** 읽습니다. [`PlDatePicker`](./date-picker)와 갈라지는 유일한 지점입니다. 거기서 경계는 어떤 날이 존재하는가에 대한 것이고 붙은 시각은 무시됩니다. 여기서는 27일 09:30이라는 최솟값이 달력에서 27일을 그대로 고를 수 있게 두고, 시계에서 오전을 흐리게 만듭니다.

그날을 고르면 이미 맞춰 둔 시각을 유지하되, 경계 밖이면 경계 안으로 옮깁니다. 08:00이 맞춰져 있거나 아직 시각이 없으면 27일을 골랐을 때 09:30이 됩니다. 경계가 분 사이에 있으면 안쪽으로 올리거나 내리므로, 09:30:15는 09:31이 되고 `showSeconds`가 켜져 있으면 다음 초가 됩니다. 시계에서 시각을 고를 때의 분도 마찬가지입니다.

"지금 이전은 안 됨" 규칙이 실제로 필요로 하는 동작이 그것이고, 일 단위 검사로는 낼 수 없습니다. 오늘 전체를 막거나 오늘 아침을 허용하거나 둘 중 하나가 됩니다.

<Demo src="date-time-picker/precision" :min-height="200">

::: fw react

<<< @/.vitepress/demos/date-time-picker/precision.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/date_time_picker/precision.dart

:::

</Demo>

## Examples

### 어느 순서로든

날을 고르면 날짜만 바뀌고 시계는 그대로, 시각을 고르면 시계만 바뀌고 날짜는 그대로입니다. 날짜를 고칠 때마다 시각을 자정으로 되돌리는 picker는 순간을 고르는 일을 순서가 정해진 작업으로 만들고, 팝업을 쓰인 순서대로 읽는 사람은 없습니다.

아직 날을 고르지 않았다면 시계는 오늘 위에 쓰이고, 나중에 날을 고르면 설정된 시각이 유지됩니다.

`closeOnSelect`가 여기서 `false`인 것도 같은 이유입니다. 순간은 답 둘이라, 푸터에 **Done**이 있습니다.

### step 간격

`hourStep`, `minuteStep`, `secondStep`은 [`PlTimePicker`](./time-picker)의 것 그대로입니다.

<Demo src="date-time-picker/steps" :min-height="200">

::: fw react

<<< @/.vitepress/demos/date-time-picker/steps.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/date_time_picker/steps.dart

:::

</Demo>

### 이름과 라벨

::: fw react

`locale` 태그 하나가 월과 요일 이름, 헤더 두 버튼의 순서, 시계가 12시간 다이얼인지, 오전/오후를 뭐라 부르는지, 그리고 trigger가 순간 전체를 어떻게 쓰는지를 정합니다.

:::

::: fw flutter

`names` 객체 하나가 월과 요일 이름, 헤더 두 버튼의 순서, 오전/오후의 말을 담습니다. 프레임워크가 대신 정해 줄 수 없는 둘이 `hour12`와 `formatValue`입니다. 이유는 [`PlDatePicker`](./date-picker)에 있습니다.

:::

<Demo src="date-time-picker/locales" :min-height="220">

<<< @/.vitepress/demos/date-time-picker/locales.tsx

</Demo>

### readOnly · disabled · error

<Demo src="date-time-picker/states" :min-height="240">

::: fw react

<<< @/.vitepress/demos/date-time-picker/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/date_time_picker/states.dart

:::

</Demo>

## Accessibility

- 달력은 [`PlDatePicker`](./date-picker)의 것 전부입니다(roving tab stop 하나, 접근성 이름은 날짜 전체). 그리고 열들은 [`PlTimePicker`](./time-picker)의 것이며, 시각을 한 문장으로 읽어 주는 live region까지 포함합니다.
- trigger는 둘이 아니라 **달력 글리프 하나만** 답니다. 컨트롤은 한 번에 두 가지를 말할 수 없고, 독자가 훑는 부분은 날짜입니다.
- 전체 정밀도 경계에 막힌 날과 시계의 행은 제자리에 남아 사용할 수 없다고 읽힙니다. 화살표 키는 막힌 날에는 그대로 멈추고, 막힌 행은 건너뛰어 고를 수 있는 다음 행으로 갑니다.
- `clearable`이면 ×는 trigger 다음에 오는 별도의 tab stop입니다. ×로 값을 지우면 포커스가 trigger로 돌아가므로, 방금 비운 field에 그대로 머뭅니다.

::: fw react

- `aria-label`은 보이는 `label` 대신 trigger의 이름이 되고, `aria-labelledby`는 그 둘보다 앞섭니다. trigger에 담긴 날짜와 시각은 어느 쪽이든 이름 뒤에 읽힙니다.
- `aria-label`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 picker를 찾을 수 있습니다.
- 막힌 날과 막힌 행 둘 다 `disabled` 속성이 아니라 `aria-disabled`를 답니다.
- `name`이 있으면 hidden input이 값을 로컬 `YYYY-MM-DDTHH:MM`으로 담습니다. `<input type="datetime-local">`이 제출하는 모양입니다. `toISOString()`은 절대 아닙니다. 서울의 picker라면 다른 날을 제출하게 됩니다.

:::

::: fw flutter

- `semanticLabel`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 picker를 찾을 수 있습니다.

:::

::: fw flutter

## React 빌드와 다른 점

| React | Flutter | 이유 |
| --- | --- | --- |
| `locale` / `format` / locale이 정하는 `hour12` | `names` / `formatValue` / `hour12: false` | [`PlDatePicker`](./date-picker)와 [`PlTimePicker`](./time-picker)가 설명하는 그 거래입니다. 프레임워크에 `Intl`이 없습니다. |
| `value` / `defaultValue` / `onValueChange` | `value` / `onChanged` | Flutter의 컨트롤은 controlled입니다. |
| hidden input, `name` | — | 참여할 네이티브 form 제출이 없습니다. |
| `aria-label` | `semanticLabel` | Flutter의 이름입니다. |
| `className`, `style`, 네이티브 속성 | — | 통과시킬 class 목록도 style 속성도 없습니다. |

:::
