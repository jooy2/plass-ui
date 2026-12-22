---
title: PlAreaChart
order: 2
---

# PlAreaChart

<p class="plass-lede">아래 공간이 채워진 선입니다. 그 채움이 차트의 주제를 바꿉니다. 선은 값이 어디로 갔는지를, 면적은 무언가가 얼마나 있었는지를 보여 줍니다. 쌓으면 그 양이 무엇으로 이루어졌는지까지 보여 줍니다.</p>

<Demo src="area-chart/hero" :min-height="320" />

::: fw react

```tsx
import { PlAreaChart } from 'plass-ui';

<PlAreaChart series={traffic} categories={months} stacked />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlAreaChart(
  series: traffic,
  categories: months,
  stacking: PlAreaStacking.total,
);
```

:::

[선 차트](./line-chart) 대신 이것을 쓸지 판단하는 기준은 그것뿐입니다. 그 양이 무엇으로도 합쳐지지 않는다면(온도, 비율, 점수) 아래의 채움은 장식이고, 그런 것이 둘 있는 차트는 서로 싸우는 두 개의 wash입니다.

## Props

<PropsTable name="PlAreaChart" />

::: fw react

`aria-label`, `aria-labelledby`, `aria-describedby`는 그림에 붙고, 나머지 네이티브 `<div>` 속성은 그림을 감싼 상자로 그대로 통과합니다. `children`과 `title`은 제외했습니다.

:::

데이터는 모든 차트가 받는 같은 [`PlassChartSeries`](./line-chart#plasschartseries)이고, `xAxis`, `yAxis`, `legend`, `tooltip`이 받는 옵션은 [line chart 페이지](./line-chart#props)에 함께 있습니다. 여기서도 `null`은 빈 곳입니다. 오히려 더 눈에 띕니다. 없는 달을 가로질러 닫힌 채움은 이어 붙인 선보다 더 넓은 면적에 지어낸 숫자를 칠하기 때문입니다.

라이브러리 전체에서 공유 축이 뜻하는 바는 [prop 규약](../../design/prop-conventions)에 있습니다.

## Examples

### stacked

각 띠가 아래 것들의 합계 위에 올라타고, 맨 위 가장자리가 합입니다. 쌓은 면적 차트가 대개 그것을 보이려고 그려지는 것이기 때문입니다.

**쌓인 띠에는 위쪽 선을 따로 긋지 않습니다.** 그러면 위의 띠가 색 있는 선으로 분리되고, 두 마크 사이의 선은 데이터가 아닌 잉크입니다. 둘을 가르는 것은 아래의 간격입니다.

### 크기가 아니라 비중

`'full'`은 각 category를 100%로 정규화해서, 차트가 크기가 아니라 **비중**에 대한 것이 되게 합니다. 값 축도 백분율로 다시 표시됩니다.

<Demo src="area-chart/share" :min-height="320">

::: fw react

<<< @/.vitepress/demos/area-chart/share.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/area_chart/share.dart

:::

</Demo>

정규화는 그림이 아니라 **데이터**에 대한 변경입니다. 축과 툴팁과 표가 모두 그 숫자가 비중이라는 데 동의하게 하는 것이 그것입니다. 툴팁은 넘긴 원래 숫자를 그대로 지닙니다. 백분율밖에 보여 주지 못하는 차트는 데이터를 버린 차트입니다.

음수에는 비중이 없습니다. 합계에 0으로 들어가고 아무것도 그리지 않으며, 원래 숫자는 툴팁과 <Fw react="표" flutter="차트가 넘기는 글" />에 남습니다. 음수 쪽이 중요하면 값을 그대로 쌓으십시오.

::: fw flutter

`stacking`은 React의 `boolean | 'full'` 대신 세 상태를 가진 enum 하나입니다. Dart에는 union 타입이 없고, 예외를 덧붙인 boolean보다 이름 붙은 세 상태가 낫습니다.

:::

### 쌓지 않은 띠는 겹칩니다

쌓지 않으면 각 띠가 기준선에서 시작해 서로 위에 놓입니다. 채움은 판이 아니라 **아래로 흐려지는 wash**입니다. 둘이 겹쳐도 읽히고, 값을 나르는 것은 위쪽의 선입니다.

<Demo src="area-chart/overlap" :min-height="320">

::: fw react

<<< @/.vitepress/demos/area-chart/overlap.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/area_chart/overlap.dart

:::

</Demo>

쌓인 띠는 대신 더 평평하고 불투명한 색을 씁니다. 거기서는 채움이 **곧** 마크이고, 흐려지는 띠에는 아래 가장자리가 없기 때문입니다.

### 기준선은 언제나 0

선과 달리 면적은 채움이 곧 크기이므로, 기준선이 0이 아니면 띠의 두께가 아무 뜻도 없어집니다. 축을 자를 수 있는 [`PlLineChart`](./line-chart)와 이 차트가 공유하지 않는 유일한 축 규칙입니다.

## Accessibility

::: fw react

이름과 진짜 컨트롤인 범례, 모든 숫자를 담은 숨은 표까지 [`PlLineChart`](./line-chart#accessibility)에 적힌 내용이 그대로 적용됩니다.

:::

::: fw flutter

이름과 series별 요약, 진짜 컨트롤인 범례까지 [`PlLineChart`](./line-chart#accessibility)에 적힌 내용이 그대로 적용됩니다.

:::

- 그림은 tab 정거장입니다. <kbd>←</kbd>와 <kbd>→</kbd>로 category를 하나씩 옮겨 다니고, <kbd>Home</kbd>과 <kbd>End</kbd>로 첫 category와 마지막 category로 갑니다. <kbd>Escape</kbd>로 읽던 값을 지우고, 닿는 category마다 거기서 보이는 series의 값과 함께 live region으로 읽힙니다. tooltip을 끄면 키는 아무것도 하지 않고 읽히는 것도 없습니다.
