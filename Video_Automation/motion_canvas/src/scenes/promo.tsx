import {makeScene2D, Rect, Txt, Layout} from '@motion-canvas/2d';
import {createRef, all, waitFor, easeOutCubic} from '@motion-canvas/core';

export default makeScene2D(function* (view) {
  view.fill('#0b1220');
  const card = createRef<Rect>();
  const title = createRef<Txt>();
  const sub = createRef<Txt>();

  view.add(
    <Rect ref={card} width={720} height={420} radius={32} fill={'#111a2e'} opacity={0}>
      <Layout layout direction={'column'} alignItems={'center'} gap={28}>
        <Txt ref={title} text={'منتج جديد'} fill={'#e8eefc'} fontSize={72} fontWeight={800} opacity={0} />
        <Txt ref={sub} text={'بسرعة وسهولة'} fill={'#38d9c0'} fontSize={40} opacity={0} />
      </Layout>
    </Rect>,
  );

  yield* card().opacity(1, 0.5);
  yield* all(title().opacity(1, 0.6), title().y(-10, 0.6, easeOutCubic));
  yield* sub().opacity(1, 0.5);
  yield* waitFor(0.6);
});
