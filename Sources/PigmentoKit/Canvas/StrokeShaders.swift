import Foundation

enum StrokeShaders {
    static let source: String = """
    #include <metal_stdlib>
    using namespace metal;

    struct StrokeVertexIn {
        float2 position [[attribute(0)]];
        float4 color    [[attribute(1)]];
        float  sdfDist  [[attribute(2)]];
    };

    struct StrokeVertexOut {
        float4 position [[position]];
        float4 color;
        float  sdfDist;
    };

    // CameraUniforms is the precomputed affine that maps a canvas point directly
    // to clip-space NDC: ndc = canvas * scale + offset.
    // With the convention that camera.origin is the canvas point under the
    // viewport's top-left corner, scale + offset are derived so that:
    //   canvas == camera.origin              → ndc (-1, +1)  (top-left)
    //   canvas == camera.origin + viewport   → ndc (+1, -1)  (bottom-right)
    struct CameraUniforms {
        float2 scale;
        float2 offset;
    };

    vertex StrokeVertexOut stroke_vertex_main(
        StrokeVertexIn vin [[stage_in]],
        constant CameraUniforms& cam [[buffer(1)]]
    ) {
        float2 canvasPos = vin.position;
        float2 ndc = canvasPos * cam.scale + cam.offset;
        StrokeVertexOut out;
        out.position = float4(ndc, 0.0, 1.0);
        out.color = vin.color;
        out.sdfDist = vin.sdfDist;
        return out;
    }

    fragment float4 stroke_fragment_main(StrokeVertexOut fin [[stage_in]]) {
        const float aaWidth = 0.5;
        float d = abs(fin.sdfDist);
        float alpha = saturate(1.0 - (d - (1.0 - aaWidth)) / aaWidth);
        return float4(fin.color.rgb, fin.color.a * alpha);
    }
    """
}
