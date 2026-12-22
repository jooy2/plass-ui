---
title: PlBarChart
order: 3
---

# PlBarChart

<p class="plass-lede">비교되는 길이입니다. 막대는 <em>얼마나</em>를 길이로 나타냅니다. 축이 0에서 시작하고 그 점만은 설득당하지 않는 이유가 그것입니다.</p>

<Demo src="bar-chart/hero" :min-height="320" />

::: fw react

```tsx
import { PlBarChart } from 'plass-ui';

<PlBarChart series={revenue} categories={regions} />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlBarChart(series: revenue, categories: regions);
```

:::

축을 자르면 두 배 긴 막대가 두 배를 뜻하기를 그만두고, 읽는 사람은 그런 일이 있었는지 알 길이 없습니다. 각 값의 크기가 아니라 변화의 모양이 중요하다면 [선 차트](./line-chart)를 쓰세요.

## Props

<PropsTable name="PlBarChart" />

::: fw react

`aria-label`, `aria-labelledby`, `aria-describedby`는 그림에 붙고, 나머지 네이티브 `<div>` 속성은 그림을 감싼 상자로 그대로 통과합니다. `children`과 `title`은 제외했습니다.

:::

데이터는 모든 차트가 받는 같은 [`PlassChartSeries`](./line-chart#plasschartseries)이고, `xAxis`, `yAxis`, `legend`, `tooltip`이 받는 옵션은 [line chart 페이지](./line-chart#props)에 함께 있습니다. 여기서도 `null`은 빈 곳이고, 그런 값에는 막대를 **그리지 않습니다**. 이 차트에서 가장 중요한 구분입니다. 길이 0인 막대와 없는 막대는 같은 그림이고, 그중 정직한 것은 하나뿐이기 때문입니다.

라이브러리 전체에서 공유 축이 뜻하는 바는 [prop 규약](../../design/prop-conventions)에 있습니다.

## Examples

### orientation

category 이름이 낱말이라면 `horizontal`이 맞습니다. 이름을 위한 열이 통째로 있고, 세로 차트에는 막대 하나의 너비밖에 없습니다.

<Demo src="bar-chart/orientation" :min-height="320">

::: fw react

<<< @/.vitepress/demos/bar-chart/orientation.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/bar_chart/orientation.dart

:::

</Demo>

모든 것이 함께 바뀝니다. 각 축이 어느 띠를 잡는지, 격자가 어느 방향인지, crosshair가 어느 쪽으로 가는지, 막대의 어느 끝이 둥근지.

### 긴 category 이름

슬롯보다 넓은 이름은 슬롯에 맞춰 잘립니다. 네 글자쯤 지나면 자른 이름으로는 둘을 구별할 수 없습니다. category 축의 `tickAngle`은 대신 라벨을 기울입니다. 기운 라벨은 이름이 아무리 길어도 축을 가로질러 한 줄만 차지하고, 나머지 자리는 plot 아래에서 씁니다.

<Demo src="bar-chart/tick-angle" :min-height="360">

::: fw react

<<< @/.vitepress/demos/bar-chart/tick-angle.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/bar_chart/tick_angle.dart

:::

</Demo>

`-90`은 라벨을 세로로 세웁니다. 가장 좁은 폭에 가장 많은 이름이 들어가지만 고개를 기울여 읽어야 합니다. plot 아래의 띠는 요청한 만큼 자라되 차트 높이의 5분의 2쯤에서 멈춥니다. 그보다 긴 이름은 여전히 잘리고, 툴팁과 표에는 전부 남아 있습니다. `orientation="horizontal"`이 또 하나의 답이고, 높이에 여유가 있다면 보통 그쪽이 낫습니다.

### stacked

나란한 막대는 "여기서 어느 series가 더 큰가"에 답합니다. 쌓인 막대는 "이 합계는 무엇으로 이루어졌나"에 답합니다. 서로 다른 질문이고, 차트에는 한 번에 하나만 물어야 합니다.

<Demo src="bar-chart/stacked" :min-height="400">

::: fw react

<<< @/.vitepress/demos/bar-chart/stacked.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/bar_chart/stacked.dart

:::

</Demo>

`'full'`은 모든 막대를 같은 길이로 만들어 차트를 크기가 아니라 **비중**에 대한 것으로 바꿉니다. [면적 차트](./area-chart)와 똑같고, 같은 이유로 그림이 아니라 데이터를 정규화합니다. 음수를 비중 없음으로 세는 것도 같습니다.

쌓인 두 조각 사이의 간격은 각자의 먼 쪽 끝에서 떼어 냅니다. 그래야 쌓인 전체가 여전히 옳은 길이가 되고, 이음매가 그 위에 그은 선이 아니라 **비쳐 보이는 시트**가 됩니다. 막대를 두른 테두리는 데이터가 아닌 잉크입니다.

### 음수

두 팔은 따로 누적되므로, 내려가는 series가 위의 것을 짧게 만들지 않습니다. 음수 막대는 기준선에서 아래로, 양수는 위로 자랍니다.

<Demo src="bar-chart/negative" :min-height="320">

::: fw react

<<< @/.vitepress/demos/bar-chart/negative.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/bar_chart/negative.dart

:::

</Demo>

**기준선은 막대 위에 다시 그립니다.** 모든 막대가 거기서 시작하고, 그 선이 시작점을 보여 줍니다. 아래에 두면 막대마다 첫 픽셀에 반쯤 가려집니다.

### rounded

모서리는 각 막대의 **데이터** 쪽 끝에서만 깎입니다. 기준선 쪽은 각진 채로 둡니다. 값이 시작하는 곳이고, 둥근 발은 축을 물결지게 만듭니다.

### barSize와 density

`barSize`는 너비가 아니라 상한입니다. 막대가 앉는 band는 plot을 category 수로 나눈 것이고, 상한 아래에서는 그 몫을 채우며, 넘으면 남는 만큼이 여백으로 남습니다. `density`는 막대가 애초에 band에서 차지할 수 있는 비율입니다.

## Accessibility

::: fw react

이름과 진짜 컨트롤인 범례, 모든 숫자를 담은 숨은 표까지 [`PlLineChart`](./line-chart#accessibility)에 적힌 내용이 그대로 적용됩니다.

:::

::: fw flutter

이름과 series별 요약, 진짜 컨트롤인 범례까지 [`PlLineChart`](./line-chart#accessibility)에 적힌 내용이 그대로 적용됩니다.

:::

- 그림은 tab 정거장입니다. <kbd>←</kbd>와 <kbd>→</kbd>로 category를 하나씩 옮겨 다니고, <kbd>Home</kbd>과 <kbd>End</kbd>로 첫 category와 마지막 category로 가며, <kbd>Escape</kbd>로 읽던 값을 지웁니다. <Fw react="orientation=&quot;horizontal&quot;" flutter="orientation: PlassOrientation.horizontal" code />이면 category가 위에서 아래로 놓이므로 <kbd>↑</kbd>와 <kbd>↓</kbd>로 옮겨 다닙니다. 닿는 category마다 거기서 보이는 series의 값과 함께 live region으로 읽힙니다. tooltip을 끄면 키는 아무것도 하지 않고 읽히는 것도 없습니다.
