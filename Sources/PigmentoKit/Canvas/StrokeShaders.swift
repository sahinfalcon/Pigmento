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

    struct CameraUniforms {
        float2 translation;
        float2 scale;
    };

    vertex StrokeVertexOut stroke_vertex_main(
        StrokeVertexIn vin [[stage_in]],
        constant CameraUniforms& cam [[buffer(1)]]
    ) {
        float2 canvasPos = vin.position;
        float2 screenPos = (canvasPos - cam.translation) * cam.scale;
        StrokeVertexOut out;
        out.position = float4(screenPos, 0.0, 1.0);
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
