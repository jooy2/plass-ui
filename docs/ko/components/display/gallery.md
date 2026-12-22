---
title: PlGallery
order: 23
---

# PlGallery

<p class="plass-lede">배치된 사진 묶음입니다. 네 가지 배치(콘택트 시트, 메이슨리, 정렬된 라이브러리, 퀼트)에 캡션과 포인터 반응, 그리고 선택적인 라이트박스가 모두 얹힙니다.</p>

<Demo src="gallery/hero" :min-height="420" />

::: fw react

```tsx
import { PlGallery } from 'plass-ui';

<PlGallery
  items={[
    { src: '/harbour.jpg', alt: 'A harbour at dusk', ratio: 4 / 3 },
    { src: '/bridge.jpg', alt: 'A bridge over a river', ratio: 3 / 2 }
  ]}
  layout="masonry"
  preview
/>;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlGallery(
  items: <PlGalleryItem>[
    PlGalleryItem(
      image: const NetworkImage('/harbour.jpg'),
      semanticLabel: 'A harbour at dusk',
      ratio: 4 / 3,
    ),
  ],
  layout: PlGalleryLayout.masonry,
  preview: true,
);
```

viewer는 트리 밖으로 떠오르므로 `preview`를 켠 갤러리 위에는 `Overlay`가 필요합니다. navigator가 있는 `WidgetsApp`과 `MaterialApp`이 모두 제공합니다.

:::

네 가지 배치가 곧 이 컴포넌트입니다. 나머지(캡션, 포인터 반응, viewer)는 넷 모두에서 같고, 그중 무엇을 쓸지는 컴포넌트 넷이 아니라 prop 하나입니다.

## Props

<PropsTable name="PlGallery" />

### PlGalleryItem

<PropsTable name="PlGalleryItem" />

::: fw react

native `<ul>` 속성은 그대로 전달됩니다. `children`은 사진이 `items`이기 때문에, `onSelect`는 이 컴포넌트의 것이 `onItemSelect`이고 event가 아니라 item을 넘기기 때문에 제외됩니다.

`className`은 목록에 붙습니다. `classNames`는 그 안의 다섯 부분(`item`, `image`, `caption`, `title`, `description`)에 닿습니다.

:::

라이브러리 전체에서 공유 축이 뜻하는 바는 [prop 규약](../../design/prop-conventions)에 있습니다.

## Examples

### layout

`grid`는 콘택트 시트입니다. 파일이 어떤 모양이든 모든 타일이 같은 모양이 됩니다. `masonry`는 사진마다 자기 비율을 지키며 열을 쌓습니다. `justified`는 비율을 지키면서 **동시에** 모든 줄을 가장자리까지 채웁니다. 사진 라이브러리가 쓰는 배치이고, 아무것도 잘리지 않으면서 남는 공간도 없는 유일한 배치입니다. `quilted`는 타일이 한 칸 이상을 차지할 수 있는 격자입니다.

<Demo src="gallery/layouts" :min-height="460">

::: fw react

<<< @/.vitepress/demos/gallery/layouts.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/layouts.dart

:::

</Demo>

메이슨리는 **아래로 내려가기 전에 옆으로 갑니다.** CSS `columns`는 첫 열을 위에서 아래까지 채우고 나서 둘째 열을 시작하므로, 1부터 12까지 번호가 매겨진 묶음은 왼쪽 가장자리를 따라 읽히고 처음 만나는 세 장이 세로로 포개집니다. 이렇게 나누면 첫 줄이 1, 2, 3이고, 그것이 주어진 순서입니다.

::: fw react

타일은 주어진 순서대로 목록 하나에 들어 있고, 각 타일을 제 lane에 그리는 일은 CSS Grid가 맡습니다. 그래서 Tab 순서와 스크린 리더도 그 순서를 따르고, 열 개수가 바뀌어 다른 lane으로 옮겨 가는 타일도 사진을 그대로 유지합니다. 다른 lane에 있는 타일의 끝을 지나 내려가는 사진은 그런 경계마다 gap 하나만큼 길게 그려지고, `caption="below"`라면 그 타일의 캡션만큼 더 길어집니다. 늘어난 높이를 사진이 어떻게 채울지는 `fit`이 정합니다.

`columns`가 정한 열 개수마다 미리 나눠 두고, 창 너비에 맞는 결과를 stylesheet가 골라 그립니다. 그래서 서버에서 렌더링한 메이슨리도 페이지의 JavaScript가 실행되기 전부터 모든 너비에서 lane 개수가 맞고, 창 크기가 바뀌어도 다시 렌더링하지 않고 새로 그립니다.

:::

::: fw flutter

타일은 주어진 순서대로 목록 하나에 들어 있고, 각 타일은 나뉘어 들어간 lane을 따라 그려집니다. Tab 순서와 스크린 리더는 한 lane을 끝까지 내려간 뒤 다음 lane으로 넘어가지 않고 그 순서를 따르며, 열 개수가 바뀌어 다른 lane으로 옮겨 가는 타일도 사진과 focus를 그대로 유지합니다.

:::

### ratio

모든 배치는 측정한 값이 아니라 item 자신의 `ratio`로 이루어집니다. 사진 마흔 장의 벽이 첫 프레임부터 제자리에 있고 파일이 도착하는 동안 다시 흐르지 않는 이유입니다. `ratio`가 없는 묶음은 갤러리의 `ratio`로 떨어지고, 메이슨리의 옷을 입은 정사각형 격자가 됩니다.

```tsx
{ src: '/dunes.jpg', alt: 'Dunes at first light', ratio: 2 }
{ src: '/terrace.jpg', alt: 'A stepped terrace', ratio: '2 / 3' }
```

::: fw react

숫자든 CSS가 쓰는 방식이든 됩니다. `2`도 `'2 / 3'`도 동작하는데, 비율은 원래 그렇게 쓰이고 이 라이브러리는 호출자에게 번역을 시키지 않기 때문입니다.

:::

::: fw flutter

`double`이고, 너비 나누기 높이입니다. 문자열 형태는 없습니다. Dart에는 맞춰야 할 CSS가 없기 때문입니다.

**여기서는 배치 둘이 측정을 하고 React에서는 하나도 하지 않습니다.** CSS는 justified를 `flex-grow`로, 퀼트를 `grid-auto-flow: dense`로 처리합니다. Flutter에는 그런 것이 없으므로 그 둘은 `LayoutBuilder` 안에서 스스로 packing합니다. 결과 배치는 같고, 다른 것은 누가 계산했는가입니다.

:::

### fit

모든 사진이 타일을 채우는 방식이고, 사진이 공간을 남긴 타일을 무엇으로 채울지는 `letterbox`가 정합니다. [`PlImage`](./image)와 같은 값을 받고, 모든 타일에 적용됩니다.

<Demo src="gallery/fit" :min-height="420">

::: fw react

<<< @/.vitepress/demos/gallery/fit.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/fit.dart

:::

</Demo>

item마다 `rotate`, `flip`, `position`, 사진 `placeholder`를 따로 줄 수 있고, `PlImage`에 줄 때처럼 그 사진에 전달됩니다. item의 `ratio`는 저장된 파일의 비율 그대로이고, 옆으로 누운 사진은 누운 모양으로 배치됩니다. `masonry`와 `justified`는 돌아간 비율을 쓰고, viewer도 돌아간 사진을 엽니다. `grid` 타일은 갤러리의 `ratio`를 지킵니다. 그것이 레이아웃의 모양이기 때문이고, 돌아간 사진이 그 타일을 어떻게 채울지는 `fit`이 정합니다.

`hover`의 `zoom`은 뒤집거나 돌린 사진에서도 그대로 동작합니다. 확대와 회전을 따로 그리기 때문입니다.

::: fw react

`loading`은 `PlImage`처럼 기본이 `lazy`입니다. 페이지 맨 위에 있는 갤러리라면 `eager`로 두세요.

:::

::: fw flutter

타일은 **화면 하나 거리 안에 들어와야** 사진을 요청합니다. 브라우저가 React 빌드에 해 주는 것과 같은 거래입니다. Flutter는 사진을 트리에 올리는 순간 디코딩하므로, 그러지 않으면 예순 장짜리 판이 한 장도 화면에 없는 채로 예순 번을 요청하게 됩니다.

읽는 것은 위쪽에서 가장 가까운 `Scrollable`입니다. 갤러리 자신에게는 스크롤이 없기 때문입니다. 내용 크기로 자라고 스크롤은 앱이 합니다. 위에 스크롤 뷰가 없는 갤러리는 이미 다 보이는 것이므로 예전처럼 모든 타일을 한 번에 짓습니다. 차례가 오기 전까지 타일은 사진이 로딩 중에 그리는 것과 같은 대역을 같은 박스로 들고 있어서, 사진이 도착해도 아무것도 움직이지 않습니다. 한 번 요청한 사진은 그대로 두므로 되돌아 스크롤해도 다시 시작하지 않습니다.

:::

### caption

`below`는 두 줄을 사진 아래에 두고, `overlay`는 옅은 사진에서도 글자가 살아남을 만큼 어두운 wash 위에 사진 밑단을 가로질러 씁니다. `hover`는 포인터와 함께 오는 `overlay`입니다.

<Demo src="gallery/captions" :min-height="520">

::: fw react

<<< @/.vitepress/demos/gallery/captions.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/captions.dart

:::

</Demo>

`title`도 `description`도 없는 타일은 `caption`이 무엇이든 캡션을 그리지 않습니다. 한 줄에 캡션 하나와 빈자리 셋이 있는 편보다 아예 없는 편이 낫습니다.

### hover

`lift`와 `dim`은 깊이와 색이고, 이 라이브러리의 다른 모든 것이 포인터에 답하는 방식입니다. `zoom`만 크기를 바꾸는데, [디자인 언어](../../design/design-language)가 명시한 예외입니다. 움직이는 것은 그대로 있는 프레임 안의 사진이고, 그 위에는 다시 그려질 글자가 없습니다.

### quilted

타일은 격자에서 `cols`개의 열과 `rows`개의 행을 차지합니다. 흐름은 **dense**입니다. 줄에 남은 자리에 비해 너무 넓은 타일은 모두를 아래로 밀지 않고 자기가 들어갈 다음 줄로 내려가며, 뒤의 좁은 타일이 그 구멍을 채웁니다.

<Demo src="gallery/quilted" :min-height="320">

::: fw react

<<< @/.vitepress/demos/gallery/quilted.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/gallery/quilted.dart

:::

</Demo>

격자보다 넓은 span은 거절하지 않고 자릅니다. `cols: 99`라고 쓴 사람이 뜻한 바가 그것입니다.

Tab 순서와 스크린 리더는 사진이 주어진 순서를 따릅니다. 그래서 앞쪽 구멍을 채운 타일도 목록에서 자기보다 앞에 있는 타일을 모두 지난 뒤에 닿습니다.

### preview

사진을 원본 크기로 열고, 나머지는 화살표 키 하나 거리에 둡니다. 캐러셀이 아닙니다. 캐러셀은 누군가에게 순서대로 보여 주는 묶음이고 이것은 다음으로 가는 길이 있는 사진 한 장입니다. 그래서 autoplay도, 순환도 없고, 화살표는 이미 본 사진으로 돌아가는 대신 양 끝에서 멈춥니다.

`full`은 타일이 썸네일일 때 쓸 더 큰 파일입니다. 사진마다 크기가 하나뿐인 묶음은 아무것도 적지 않아도 됩니다.

```tsx
{ src: '/thumb/harbour.jpg', full: '/full/harbour.jpg', alt: 'A harbour at dusk' }
```

열린 사진의 파일이 도착하기 전까지 viewer는 항목의 `ratio` 모양으로, 없으면 정사각형으로 자리를 잡아 둡니다. 열려 있던 사진이 `items`에서 빠지면 남은 것 중 마지막 사진으로 옮기고, 남은 사진이 없으면 닫힙니다.

::: fw react

viewer는 `React.lazy` 뒤에 있으므로, 아무도 열지 않은 라이트박스에 썸네일 벽이 비용을 치르지 않습니다. 읽는 사람이 처음 타일을 가리키거나 focus하거나 터치할 때 받아 옵니다. [`PlImage`](image)가 같은 prop으로 하는 것과 같은 거래입니다. 한 번 더 시도해도 받아 오지 못하면 viewer는 열리지 않고 throw도 하지 않으며, 다음에 타일을 누를 때 다시 받아 옵니다.

:::

::: fw flutter

타일은 [`PlImage`](image)처럼 사진을 타일 크기로 디코드합니다. viewer는 열린 사진을, `full`이 있으면 그것을, 화면에서 보이는 영역 안에 들어가는 크기로 디코드합니다.

:::

## Accessibility

- 이름이 붙은 진짜 `role="list"`이고, 사진 하나당 `role="listitem"` 하나입니다.
- 타일은 눌렀을 때 무슨 일이 일어날 때만 button입니다. 이름은 **사진 자신의 말에 세트 안의 위치를 더한 것**으로, "A harbour at dusk — 1 of 6"과 같은 형태입니다. 그래서 썸네일 벽을 tab으로 지나가는 사람은 전체 몇 중 몇 번째에 있는지 듣습니다. <Fw react="alt" flutter="semanticLabel" code />이 빈 사진은 위치만으로 이름이 붙습니다.
- 누를 수 있는 타일이 캡션을 그리면 그 `title`과 `description`이 <Fw react="aria-describedby" flutter="hint" code />로 button을 설명하고, 이름은 그대로입니다. `hover` 캡션은 포인터가 보여 주기 전에도 읽히고, 캡션이 `none`인 타일에는 읽을 것이 없습니다.
- 위치를 말하는 부분은 라벨 묶음의 `galleryItem`에서 오므로 번역된 페이지에서는 그 언어로 읽힙니다. 갤러리 하나만 다르게 하려면 `itemLabel`을 주면 됩니다. 언어마다 어순이 다르기 때문에 둘 다 슬롯이 든 문자열이 아니라 콜백입니다.
- viewer의 화살표 키는 버튼이 아니라 시트에 묶여 있습니다. focus는 읽는 사람이 마지막으로 둔 자리에 있고, 한 곳에서만 동작하는 키는 나머지 모든 곳에서 고장 난 키로 보입니다.
- viewer의 카운터는 live region입니다. 화살표 키가 어디에 닿았는지, 그 사진을 볼 수 없는 사람에게도 알려 줍니다.
