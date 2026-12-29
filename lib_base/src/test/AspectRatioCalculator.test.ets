import { describe, it, expect } from '@ohos/hypium';
import { calculateSurfaceSize } from '../main/ets/base/view/AspectRatioCalculator';
import { AspectRatio } from '../main/ets/base/view/AspectRatio';

export default function aspectRatioCalculatorTest() {
    describe('AspectRatioCalculator', () => {
        const viewWidth = 400;
        const viewHeight = 300;

        it('contain_16_9', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1600, 900, AspectRatio.W_16_9);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(225);
        });

        it('fill_16_9', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1600, 900, AspectRatio.FILL);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });

        it('stretch_16_9', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1600, 900, AspectRatio.STRETCH);
            expect(size.width).assertEqual(534);
            expect(size.height).assertEqual(300);
        });

        it('contain_4_3', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1024, 768, AspectRatio.W_4_3);
            expect(size.width).assertEqual(399);
            expect(size.height).assertEqual(300);
        });

        it('fill_4_3', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1024, 768, AspectRatio.FILL);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });

        it('stretch_4_3', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1024, 768, AspectRatio.STRETCH);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });

        it('contain_21_9', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 2100, 900, AspectRatio.W_21_9);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(172);
        });

        it('fill_21_9', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 2100, 900, AspectRatio.FILL);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });

        it('stretch_21_9', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 2100, 900, AspectRatio.STRETCH);
            expect(size.width).assertEqual(700);
            expect(size.height).assertEqual(300);
        });

        it('contain_9_16_auto', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1080, 1920, AspectRatio.AUTO);
            expect(size.width).assertEqual(169);
            expect(size.height).assertEqual(300);
        });

        it('fill_9_16_auto', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1080, 1920, AspectRatio.FILL);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });

        it('stretch_9_16_auto', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1080, 1920, AspectRatio.STRETCH);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(225);
        });

        it('contain_auto', 0, () => {
            const size = calculateSurfaceSize(500, 500, 1600, 900, AspectRatio.AUTO);
            expect(size.width).assertEqual(500);
            expect(size.height).assertEqual(282);
        });

        it('fill_auto', 0, () => {
            const size = calculateSurfaceSize(500, 500, 1600, 900, AspectRatio.FILL);
            expect(size.width).assertEqual(500);
            expect(size.height).assertEqual(500);
        });

        it('contain_custom_1_1', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 0, 0, AspectRatio.CUSTOM, 1);
            expect(size.width).assertEqual(300);
            expect(size.height).assertEqual(300);
        });

        it('fill_1_1', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1000, 1000, AspectRatio.FILL);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });

        it('stretch_1_1', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 1000, 1000, AspectRatio.STRETCH);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(400);
        });

        it('invalid_view_size', 0, () => {
            const size = calculateSurfaceSize(0, 300, 1600, 900, AspectRatio.AUTO);
            expect(size.width).assertEqual(0);
            expect(size.height).assertEqual(0);
        });

        it('auto_without_video_size', 0, () => {
            const size = calculateSurfaceSize(viewWidth, viewHeight, 0, 0, AspectRatio.AUTO);
            expect(size.width).assertEqual(400);
            expect(size.height).assertEqual(300);
        });
    });
}
