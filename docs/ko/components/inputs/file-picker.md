---
title: PlFilePicker
order: 9
---

# PlFilePicker

<p class="plass-lede">파일을 골라 넣는 상자입니다. 들어온 파일을 <code>accept</code>, <code>maxSize</code>, <code>maxFiles</code>로 검사하고, 돌려보낸 것을 전부 알려 줍니다.</p>

<Demo src="file-picker/hero" :min-height="260" />

::: fw react

```tsx
import { PlFilePicker } from 'plass-ui';

<PlFilePicker label="Attachments" multiple maxFiles={4} value={files} onFilesChange={setFiles} />;
```

:::

::: fw flutter

```dart
import 'package:plass_ui/plass_ui.dart';

PlFilePicker(
  label: const Text('Attachments'),
  multiple: true,
  maxFiles: 4,
  value: files,
  onBrowse: () async => myPickerPlugin.pick(),
  onFilesChanged: (List<PlFile> next) => setState(() => files = next),
);
```

**picker는 고르지 않습니다.** 이 패키지에는 의존성이 없고, 파일 시스템에 닿는 것은 그 일을 하는 모든 Flutter 앱에서 플러그인의 몫입니다. 그래서 앱 자신의 picker가 실행되는 자리가 `onBrowse`입니다. 컴포넌트가 쥐는 것은 그 이후의 전부입니다. 규칙, 목록, 삭제, 그리고 상자 자체.

:::

## Props

<PropsTable name="PlFilePicker" />

::: fw react

네이티브 `<div>` 속성은 wrapper로 그대로 전달되지만, `aria-label`, `aria-labelledby`, `aria-describedby`는 browse 버튼에 붙습니다. `color`, `defaultValue`, `title`, `children`은 넷 다 여기서는 Plass의 prop이라 제외됩니다.

wrapper는 드롭 영역이기도 합니다. 레이블과 안내 문구까지 포함해 필드 어디에 파일을 놓아도 picker로 들어가고, `data-testid`로 찾은 요소에 보낸 드래그 이벤트도 여기에 닿습니다. `onDragEnter`, `onDragOver`, `onDragLeave`, `onDrop`은 picker가 이벤트를 처리한 뒤 호출자에게도 그대로 전달됩니다.

상자에서 몇 픽셀 벗어나 놓은 파일은 브라우저가 처리해서, 페이지 대신 그 파일을 열거나 내려받습니다. `preventDocumentDrop`을 켜면 picker가 마운트되어 쓸 수 있는 동안에는 그러지 않습니다. 페이지의 나머지 위로 끌고 온 파일에는 드롭 불가 포인터가 뜨고, 놓아도 떨어지지 않습니다. 파일을 직접 받는 드롭 대상은 그대로 둡니다.

`formatFileSize`도 함께 export되므로, 목록을 직접 그리는 쪽에서도 같은 단위로 크기를 찍을 수 있습니다.

:::

::: fw flutter

**Controlled**입니다. picker를 움직이는 방법은 언제나 `value`와 `onFilesChanged`입니다.

### PlFile

<PropsTable name="PlFile" />

`PlFile`은 일부러 `dart:io`의 `File`도, 그것을 감싼 무언가도 아닙니다. 상자가 그리는 것은 이름과 크기이고 규칙이 읽는 것은 이름과 크기와 종류이므로, 물어보는 것도 그것뿐입니다. `source`는 앱 자신의 객체를 손대지 않고 실어 나르므로, 반대쪽에서 그대로 돌려받습니다.

`readableSize`는 파일 목록을 읽는 사람이 기대하는 단위로 `1.4 MB`를 찍고, `matches`가 `accept` 검사입니다. 목록을 직접 그리는 쪽에서도 둘 다 쓸 수 있습니다.

:::

라이브러리 전체에서 공유 축(`variant` `size` `color` `density` `elevation`)이 뜻하는 바는 [prop 규칙](../../design/prop-conventions)에 있습니다.

## Examples

### variant

셋 다 **점선** 테두리를 쓰고, 라이브러리에서 실선이 아닌 선을 긋는 유일한 자리입니다. 장식이 아닙니다. 점선 사각형은 "여기에 떨어뜨릴 수 있다"는 뜻으로 굳어진 관습이고, `PlCard`처럼 생긴 dropzone은 아무도 떨어뜨려 보지 않는 `PlCard`입니다.

테두리는 쉬고 있을 때 중립색이고, 포인터가 올라온 뒤에야 색 계열을 입습니다. `glass` `PlButton`과 같은 방식입니다.

<Demo src="file-picker/variants" :min-height="200">

::: fw react

<<< @/.vitepress/demos/file-picker/variants.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/variants.dart

:::

</Demo>

### accept · maxSize · maxFiles

<Fw react="`accept`는 input에 붙기도 하고, 드롭에도 그대로 적용됩니다. 브라우저는 이 속성을 자기 대화상자에만 강제하고 그 밖에는 아무 데도 적용하지 않으므로, 속성만 걸어 둔 dropzone은 드래그로 들어오는 순간 무엇이든 받아들입니다." flutter="`accept`는 `onBrowse`가 돌려준 것에 적용됩니다. 그것을 찾아 준 플러그인이 같은 말을 들었는지와는 무관합니다. 말해 놓고 강제하지 않는 규칙은 규칙이 아닙니다." />

`maxFiles`는 한 번의 드롭이 아니라 이미 쥐고 있는 것과 합쳐 셉니다. "파일 다섯 개를 떨어뜨릴 수 있다"와 "파일 다섯 개까지 가질 수 있다"의 차이이고, 이 prop이 뜻하는 것은 후자입니다.

돌려보낸 파일이 있으면 상자 아래에 이유를 한 줄씩, 개수와 함께 적습니다. 같은 말을 앱이 따로 하고 있다면 `showRejections={false}`로 끕니다. 이 메시지는 필드의 `error`가 아닙니다. 돌려보낸 파일은 값에 닿은 적이 없으니 값이 틀린 것도 아니고, 그래서 invalid로 표시하지도 않습니다.

나머지 반쪽이 <Fw react="onReject" flutter="onRejected" code />이고, 끄든 켜든 호출됩니다. 거절을 기록하거나, 컴포넌트가 말할 수 있는 것보다 더 말하거나, 다시 시도하게 만들 때 앱이 여기에 붙습니다.

<Demo src="file-picker/rejections" :min-height="280">

::: fw react

<<< @/.vitepress/demos/file-picker/rejections.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/rejections.dart

:::

</Demo>

### <Fw react="onAdd" flutter="onAdded" />

<Fw react="onAdd" flutter="onAdded" code />는 묶음 하나마다 <Fw react="onReject" flutter="onRejected" code />와 <Fw react="onFilesChange" flutter="onFilesChanged" code /> 다음에 한 번 호출되고, 그 묶음에서 남긴 파일과 돌려보낸 파일을 함께 받습니다. 쓸 만한 파일이 하나도 없을 때만 오류를 보이는 것처럼, 두 쪽이 다 필요한 규칙은 여기에 둡니다.

::: fw react

묶음은 드롭 한 번이나 대화상자 선택 한 번이고, 어느 쪽인지는 `source`가 알려 줍니다. 파일이 없는 드래그와 지우기에는 호출되지 않습니다.

:::

::: fw flutter

묶음은 `onBrowse`가 돌려준 선택 한 번이고, `PlFileBatch`로 전달됩니다. 아무것도 찾지 못한 선택과 지우기에는 호출되지 않습니다.

:::

<Demo src="file-picker/batch" :min-height="240">

::: fw react

<<< @/.vitepress/demos/file-picker/batch.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/batch.dart

:::

</Demo>

### 한 번에 한 파일

`multiple`이 없으면 상자는 정확히 파일 하나를 쥐고, 새 파일이 들어오면 `count`로 거절되는 대신 그것을 대체합니다. 아바타 선택기가 원하는 동작입니다.

<Demo src="file-picker/single" :min-height="240">

::: fw react

<<< @/.vitepress/demos/file-picker/single.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/single.dart

:::

</Demo>

### size

상자의 여백과 안쪽 글자를 함께 움직입니다. 여백이 시트의 사다리가 아니라 자기 사다리를 쓰는 이유는, dropzone의 크기를 정하는 것이 안에 쓰인 글이 아니라 받아 내야 할 동작이기 때문입니다. 글자 한 줄 높이의 과녁은 빗나가는 과녁입니다.

<Demo src="file-picker/sizes" :min-height="420">

::: fw react

<<< @/.vitepress/demos/file-picker/sizes.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/sizes.dart

:::

</Demo>

### disabled · error

<Demo src="file-picker/states" :min-height="220">

::: fw react

<<< @/.vitepress/demos/file-picker/states.tsx

:::

::: fw flutter

<<< @/../packages/flutter/example/lib/demos/file_picker/states.dart

:::

</Demo>

## Accessibility

::: fw react

- 누를 수 있는 영역은 진짜 `<button>`입니다. 포커스 순서에 들어가고 <kbd>Enter</kbd>와 <kbd>Space</kbd>에 반응합니다. 드래그 앤 드롭은 거기에 더해진 것이지 유일한 통로가 아닙니다.
- 버튼의 이름은 `label`이 먼저이고 버튼 자신의 `title`과 `hint`가 뒤따릅니다. 그래서 한 화면의 picker 두 개가 똑같이 읽히지 않습니다. 보이는 `label`이 있든 없든 `aria-label`이 그 이름에서 label의 자리를 대신하고, `aria-labelledby`는 그 둘보다 앞섭니다.
- `aria-label`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 picker를 찾을 수 있습니다.
- `<input type="file">`은 `display: none`이 아니라 화면 밖으로 잘려 DOM에 남습니다. 전자는 일부 브라우저에서 focus를 받을 수 없게 만들고, 네이티브 form 검증에서도 빠지게 합니다.
- input은 화면에 보이는 목록을 그대로 담습니다. 그래서 `name`이 있는 form은 끌어다 놓은 파일을 제출하고, 지우거나 거절된 파일은 제출하지 않습니다.
- `description`과 `error`는 `aria-describedby`로 버튼에 연결되고, error는 `aria-invalid`도 함께 세웁니다.
- 돌려보낸 이유는 `role="status"`입니다. 읽던 것을 끊지 않고 그 뒤에 읽힙니다. `aria-invalid`는 세우지 않습니다. 돌려보낸 파일은 값에 닿은 적이 없습니다.
- 파일 목록은 browse 버튼 바깥의 진짜 `<ul>`입니다. 지우기 버튼을 다른 버튼 안에 넣을 수는 없기 때문입니다. 그래도 드롭 영역 안에는 남아 있어서, 목록 위에서 놓은 파일도 페이지가 아니라 picker로 들어갑니다.
- 각 지우기 버튼은 지우는 파일 이름을 포함한 접근 가능한 이름을 가집니다. 스크린리더가 "Remove" 세 개가 아니라 서로 다른 버튼 셋을 읽습니다.
- 파일이 위에 올라오면 영역이 색 계열의 옅은 색으로 물들고, 점선 테두리가 ring 색을 띠고, 상자 바깥으로 옅은 halo가 퍼집니다. 커지지도 떠오르지도 않습니다. 조준하는 동안 움직이는 과녁은 빗나가는 과녁입니다.

:::

::: fw flutter

- 상자는 버튼으로 읽힙니다. focus 순서에 들어가고 <kbd>Enter</kbd>와 <kbd>Space</kbd>에 반응합니다. 앱이 덧붙이는 드롭 처리는 거기에 더해진 것이지 유일한 통로가 아닙니다.
- 버튼의 이름은 `label`이 먼저이고 버튼 자신의 `title`과 `hint`가 뒤따릅니다. 그래서 한 화면의 picker 두 개가 똑같이 읽히지 않습니다. 보이는 `label`이 있든 없든 `semanticLabel`이 그 이름에서 label의 자리를 대신하고, 그려진 label은 그때 한 번 더 읽히지 않습니다.
- `semanticLabel`에는 보이는 라벨의 낱말을 담으세요. 그래야 그 낱말을 음성 제어 도구에 말하는 사용자도 이 picker를 찾을 수 있습니다.
- 파일 목록은 상자 바깥에 있습니다. 버튼 안의 지우기 버튼은 한 번 누르면 두 번 발생하는 누름이기 때문입니다.
- 각 지우기 버튼은 지우는 파일 이름을 포함한 이름을 가집니다. 스크린리더가 "Remove" 세 개가 아니라 서로 다른 버튼 셋을 읽습니다.
- 돌려보낸 이유는 live region입니다. 읽던 것을 끊지 않고 그 뒤에 읽힙니다. 필드를 invalid로 표시하지도 않습니다. 돌려보낸 파일은 값에 닿은 적이 없습니다.
- `dragging`이 서면 상자가 색 계열의 옅은 색으로 물들고, 점선 테두리가 ring 색을 띠고, 바깥으로 옅은 halo가 퍼집니다. 커지지도 떠오르지도 않습니다. 조준하는 동안 움직이는 과녁은 빗나가는 과녁입니다.
- `error`는 색 계열 전체를 `danger`로 돌려세웁니다. 테두리와 ring, 메시지가 함께 넘어갑니다.

:::

::: fw flutter

## React 빌드와 다른 점

| React | Flutter | 이유 |
| --- | --- | --- |
| 스스로 파일 대화상자를 엶 | `onBrowse`가 앱의 picker를 실행 | 플러그인 없이는 Flutter에 파일 대화상자가 없고, 이 패키지에는 의존성이 없습니다. 규칙은 여기 남고, picker는 앱의 것입니다. |
| 드래그 앤 드롭 | 앱이 세워 주는 `dragging` | OS 수준의 드래그도 없습니다. 그 상태의 생김새는 컴포넌트의 것이고, 감지는 앱의 것입니다. |
| `preventDocumentDrop` | — | OS 수준의 드래그가 없으니 잘못 놓인 파일이 바꿔 버릴 페이지도 없습니다. |
| `File` | `PlFile` | 이름과 크기, 종류, 그리고 실려 오는 앱 자신의 객체. 패키지는 아무것도 열지 않습니다. |
| export되는 `formatFileSize` | `PlFile.readableSize` | 같은 숫자를, 그것이 붙은 것 위에서. |
| `value` / `defaultValue` / `onFilesChange` | `value` / `onFilesChanged` | Flutter의 컨트롤은 controlled이고, 콜백 이름도 Flutter의 것입니다. |
| `icon={null}` | `showIcon: false` | Dart에는 `null`도 위젯도 아닌 값이 없으니, "치워라"가 자기 이름을 갖습니다. |
| 숨은 input, `name`, `required` | — | 함께 제출될 네이티브 form이 없습니다. |
| `aria-label` | `semanticLabel` | Flutter의 이름입니다. |
| `id`, `aria-describedby`, `aria-invalid` | — | 여기서는 무엇도 id로 다른 것을 가리키지 않습니다. 라벨과 메시지는 컴포넌트의 일부입니다. |
| `className`, `style`, 네이티브 속성 | — | 전달할 클래스 목록도 style 속성도 없습니다. |

:::
