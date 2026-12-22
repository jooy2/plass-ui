---
title: PlToastProvider
order: 5
---

# PlToastProvider

<p class="plass-lede">스스로 나타나 무슨 일이 있었는지 말하고 사라지는 메시지입니다. 앱을 <code>PlToastProvider</code>로 한 번 감싸고, 그 아래 어디서든 올립니다.</p>

<Demo src="toast/hero" :min-height="120" />

::: fw react

```tsx
import { PlToastProvider, usePlToast } from 'plass-ui';

<PlToastProvider>
  <App />
</PlToastProvider>;

// 그 아래 어디서든
const toast = usePlToast();

toast.add({ color: 'success', title: 'Saved', description: 'Your changes are live.' });
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

WidgetsApp(
  // …
  builder: (BuildContext context, Widget? child) => PlToastProvider(child: child!),
);

// 그 아래 어디서든
PlToastProvider.of(context).show(
  const PlToast(
    color: PlassColor.success,
    title: Text('Saved'),
    description: Text('Your changes are live.'),
  ),
);
```

provider는 앱을 감싸지 말고 앱 안에 두세요. 앱 바깥에는 아직 `Directionality`가 없습니다. `Overlay`는 필요 없으므로 `builder`에 두면 알맞습니다. `MaterialApp`에서는 토스트의 글자가 앱의 글꼴을 쓰도록 투명한 `Material`로 감싸세요. 방법은 [시작하기](../../guide/getting-started#위쪽에-필요한-provider-하나)에 있습니다.

:::

## Props

### PlToastProvider

<PropsTable name="PlToastProvider" />

토스트가 **어떻게 보일지**는 전부 provider에서 정해집니다(스택이 놓이는 자리, 너비, 재질, 지속 시간). 그래서 호출하는 자리는 마땅히 그래야 할 한 가지, 무슨 일이 있었는지만 말합니다.

`elevation`은 없습니다. 토스트는 페이지 위에 떠 있으므로 그림자가 언제나 사다리 꼭대기이고, `PlSelect`의 목록, `PlModal`의 시트, `PlTooltip`의 판과 같습니다.

::: fw react

### usePlToast

<PropsTable name="usePlToast" />

컴포넌트가 아니라 훅인 이유는, 토스트가 필요해지는 순간에 호출하는 쪽이 가진 것은 트리 안의 자리가 아니라 클릭 핸들러이기 때문입니다. 메시지마다 상태를 하나씩 두고 계속 마운트해 두어야 하는 `<PlToast open={…} />`는 이 컴포넌트가 피하려고 존재하는 바로 그 모양입니다.

### PlToastOptions

<PropsTable name="PlToastOptions" />

:::

::: fw flutter

### PlToastController

<PropsTable name="PlToastController" />

`PlToastProvider.of(context)`가 하나를 돌려줍니다. 위젯이 아니라 컨트롤러인 이유는, 토스트가 필요해지는 순간에 호출하는 쪽이 가진 것은 트리 안의 자리가 아니라 콜백이기 때문입니다. 메시지마다 상태를 하나씩 두고 계속 마운트해 두어야 하는 `PlToast(open: …)`는 이것이 피하려고 존재하는 바로 그 모양입니다.

### PlToast

<PropsTable name="PlToast" />

`PlToast`는 위젯이 아니라 **메시지**입니다. `show`에 건네는 것이 이것이고, 여기 있는 무엇도 호출하는 쪽이 트리에 넣지 않습니다.

:::

라이브러리 전체에서 공유 축(`variant` `size` `color` `density`)이 뜻하는 바는 [prop 규칙](../../design/prop-conventions)에 있습니다.

## Examples

### position

`side`와 `align` 쌍이 아니라 한 단어인 이유는 둘이 독립적이지 않기 때문입니다. 토스트 스택은 언제나 위나 아래에 고정되지 옆에 붙지 않고, `left`/`right`를 "side"로 내주면 어떤 레이아웃도 살아남지 못하는 화면 한가운데 스택을 부르게 됩니다.

스택은 화면 가장자리뿐 아니라 카메라 컷아웃과 홈 인디케이터에서도 떨어져 있습니다.

::: fw react

그 공간은 `env(safe-area-inset-*)`입니다. 브라우저는 viewport meta 태그에 `viewport-fit=cover`가 있는 페이지에만 그 inset 값을 줍니다. 없으면 아무것도 더해지지 않습니다.

:::

<Demo src="toast/positions" :min-height="200">

::: fw react

<<< @/.vitepress/demos/toast/positions.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/toast/positions.dart

:::

</Demo>

### variant와 color

둘 다 provider의 기본값이고 개별 토스트가 덮어씁니다. 그래서 페이지는 하나의 집안 스타일을 가지면서도, 오류 하나만은 오류처럼 보이게 할 수 있습니다.

각 계열은 자기 색만이 아니라 자기 모양도 그립니다. 빨간색으로만 "잘못됐다"고 알리는 토스트는 일부 독자에게만 닿는 토스트입니다.

<Demo src="toast/variants" :min-height="120">

::: fw react

<<< @/.vitepress/demos/toast/variants.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/toast/variants.dart

:::

</Demo>

<Demo src="toast/colors" :min-height="120">

::: fw react

<<< @/.vitepress/demos/toast/colors.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/toast/colors.dart

:::

</Demo>

### 액션, 그리고 timeout: 0

`actionLabel`을 넘기는 것이 액션 버튼을 나타나게 합니다. 독자가 무언가 해야 하는 토스트에는 `timeout: 0`도 함께 주세요. 읽히기 전에 사라진 토스트는 아무 말도 하지 않은 것입니다.

### update

id를 다시 쓰면 그 토스트가 제자리에서 갱신되고 타이머가 다시 시작됩니다. "업로드 중… / 업로드됨"이 원하는 것이 그것입니다: 겹쳐 쌓인 두 개가 아니라, 마음을 바꾼 하나.

<Demo src="toast/update" :min-height="120">

::: fw react

<<< @/.vitepress/demos/toast/update.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/toast/update.dart

:::

</Demo>

### <Fw react="promise" flutter="showFuture" />

<Fw react="promise" flutter="future" />를 따라가는 토스트 하나입니다. 진행되는 동안에는 로딩 메시지, 그다음에는 성공이나 실패. 로딩 상태는 무엇을 요청했든 열린 채로 붙들리므로 느린 요청이 자기 토스트를 지워 버리지 못하고, 같은 토스트가 그대로 답이 됩니다. 시작을 지켜본 독자가 옆에 두 번째가 나타나는 것이 아니라 그것이 끝나는 것을 봅니다.

<Demo src="toast/promise" :min-height="120">

::: fw react

<<< @/.vitepress/demos/toast/promise.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/toast/future.dart

:::

</Demo>

## Accessibility

::: fw react

- 어렵고, 잘 동작할 때는 보이지 않는 부분은 Base UI가 가집니다. 타이머와 hover·창 blur에서의 일시정지, limit, 스와이프, F6 focus 단축키, 그리고 난데없이 나타난 메시지가 스크린리더에 닿게 하는 live region.
- `priority`가 어느 live region인지를 고릅니다. `high`는 읽고 있던 것을 끊고 `low`는 쉬는 지점을 기다립니다. 오류는 끊을 만하고 저장 확인은 그렇지 않습니다.
- Tab으로 토스트와 그 ×에 차례로 닿고, **F6**은 페이지 어디에서든 focus를 스택으로 곧장 옮깁니다. focus나 포인터가 스택 안에 들어오기 전까지 ×는 접근성 트리에서 숨겨지므로, 페이지를 훑는 스크린리더가 이미 사라졌을지도 모르는 메시지의 버튼을 만나지 않습니다.
- `limit`에 밀려난 토스트는 다시 돌아올 수 있도록 DOM에 남고, 기다리는 동안에는 아무 말도 하지 않습니다.
- 스택은 전체 너비에 걸쳐 `pointer-events-none`입니다. 그래서 페이지 위나 아래를 가로지르는 그 띠가 앱 전체를 가로막는 벽이 되지 않습니다. 이벤트는 토스트 자신이 되찾아 갑니다.

:::

::: fw flutter

- `priority`와 상관없이 모든 토스트가 live region입니다. 그래서 읽는 사람이 거기로 옮겨 가지 않아도 스크린 리더가 토스트를 읽어 줍니다. Flutter의 live region에는 정중함 단계가 polite 하나뿐이라, `high`도 React 빌드처럼 읽던 것을 끊지는 못합니다. 두 priority 모두 읽는 사람이 잠시 멈출 때 읽힙니다.
- 포인터가 스택 위에 머무르면 시계가 멈춥니다. 토스트 위에 머무른 포인터는 그것을 읽고 있는 독자이기 때문입니다. 토스트를 손가락으로 누르고 있을 때, 키보드 focus가 액션이나 × 위에 있을 때, 앱이 백그라운드로 가거나 창의 focus를 잃었을 때도 멈춥니다. 이 모두가 풀리면 멈춘 지점부터가 아니라 처음부터 다시 셉니다.
- `limit` 뒤에서 기다리는 토스트에는 시계가 아예 없습니다. 읽히고 있지 않으니 아직 삶이 시작되지 않은 것이고, 화면에 닿을 때 하나를 받습니다.
- 무엇도 포인터를 무시하라고 지시받지 않았고, 그럴 필요도 없습니다. 띠는 `Align`이고, `Align`은 자기 자식만 hit-test하지 그 주위의 자리는 하지 않으므로, 띠의 빈 부분 아래 페이지에는 평소대로 닿습니다.
- ×와 액션은 토스트 자신 위의 평범한 focus stop입니다.

:::

::: fw flutter

## React 빌드와 다른 점

| React | Flutter | 이유 |
| --- | --- | --- |
| `usePlToast()` | `PlToastProvider.of(context)` | 위에 있는 것에 닿는 Flutter 자신의 방식입니다. |
| `add`, `close`, `update`, `promise` | `show`, `close`, `update`, `showFuture` | 같은 넷을 Dart의 말로 옮긴 것입니다. |
| `PlToastOptions` | `PlToast` | 컴포넌트의 이름이 붙은 것이 메시지입니다. 호출하는 쪽이 쓰는 것이 그것이기 때문입니다. |
| 밀리초인 `timeout` | `Duration` | 시간 길이에 대한 Dart 자신의 타입입니다. `Duration.zero`는 여전히 "닫을 때까지"를 뜻합니다. |
| `icon: false` | `showIcon: false` | Dart에는 `null`도 위젯도 아닌 값이 없으니, "치워라"가 자기 이름을 갖습니다. |
| `priority: 'high' \| 'low'` | 둘 다 polite live region | Flutter의 live region에는 정중함 단계가 하나뿐이고, 두 번째 단계를 나타낼 `alert`와 `status` role은 live region에 함께 달 수 없습니다. |
| portal과 `pointer-events-none` | provider 안의 레이어 | provider는 이미 덮어야 할 모든 것 위에 있으니 portal할 곳이 없고, `Align`은 지시받지 않아도 포인터를 지나가게 둡니다. |
| 스와이프로 치우기, F6 단축키 | — | 둘 다 앱 자신의 제스처와 경쟁하지 않는 Flutter 대응물이 없습니다. ×는 언제나 거기 있습니다. |
| hover에서 타이머 일시정지·재개 | 포인터, 손가락, focus, 앱이 모두 돌아오면 시계가 처음부터 | 방금 다 읽은 독자에게는 남은 2초가 아니라 온전한 수명을 다시 주는 편이 낫습니다. |
| `className`, `style` | — | 전달할 클래스 목록도 style 속성도 없습니다. |

:::
