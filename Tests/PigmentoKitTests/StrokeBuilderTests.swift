import Testing
@testable import PigmentoKit

@Test func builderBeginRecordsFirstSampleWithZeroVelocity() {
    var b = StrokeBuilder(streamline: 0.5, vMax: 4000)
    b.begin(at: SIMD2(x: 10, y: 20), atTime: 0)
    let samples = b.finalize(id: 1, colorIndex: 0, widthLevel: 1).samples
    #expect(samples.count == 1)
    #expect(samples[0].v == 0)
}

@Test func builderAppendComputesVelocity() {
    var b = StrokeBuilder(streamline: 0, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    b.append(x: 40, y: 0, t: 0.01)
    let samples = b.finalize(id: 1, colorIndex: 0, widthLevel: 1).samples
    #expect(samples.count == 2)
    #expect(abs(samples[1].v - 1.0) < 0.05)
}

@Test func builderClampsHighVelocityToOne() {
    var b = StrokeBuilder(streamline: 0, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    b.append(x: 100, y: 0, t: 0.01)
    let samples = b.finalize(id: 1, colorIndex: 0, widthLevel: 1).samples
    #expect(samples[1].v == 1.0)
}

@Test func builderStreamlineLagsSamples() {
    var b = StrokeBuilder(streamline: 0.5, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    b.append(x: 10, y: 0, t: 0.1)
    let samples = b.finalize(id: 1, colorIndex: 0, widthLevel: 1).samples
    #expect(samples.count == 2)
    #expect(abs(samples[1].x - 5) < 0.01)
}

@Test func builderRDPSimplifiesOnFinalize() {
    var b = StrokeBuilder(streamline: 0, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    for i in 1...20 {
        b.append(x: Double(i), y: 0, t: Double(i) * 0.01)
    }
    let stroke = b.finalize(id: 1, colorIndex: 0, widthLevel: 1)
    #expect(stroke.samples.count < 5)
}

@Test func builderPredictedSampleExtrapolatesLinearly() {
    var b = StrokeBuilder(streamline: 0, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    b.append(x: 10, y: 0, t: 0.01)
    b.append(x: 20, y: 0, t: 0.02)
    if let predicted = b.predictedSample(forFrameTime: 0.025) {
        #expect(abs(predicted.x - 25) < 0.1)
        #expect(abs(predicted.y) < 0.01)
    } else {
        Issue.record("predictedSample returned nil")
    }
}

@Test func builderPredictedSampleReturnsNilIfTooFewPoints() {
    var b = StrokeBuilder(streamline: 0, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    #expect(b.predictedSample(forFrameTime: 1.0) == nil)
}

@Test func builderFinalizedStrokeHasMonotonicTimes() {
    var b = StrokeBuilder(streamline: 0, vMax: 4000)
    b.begin(at: SIMD2(x: 0, y: 0), atTime: 0)
    for i in 1...10 {
        b.append(x: Double(i), y: Double(i) * 0.3, t: Double(i) * 0.01)
    }
    let stroke = b.finalize(id: 1, colorIndex: 0, widthLevel: 1)
    let times = stroke.samples.map(\.t)
    for i in 1..<times.count {
        #expect(times[i] >= times[i-1])
    }
}
