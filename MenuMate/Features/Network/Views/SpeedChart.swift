import SwiftUI
import Charts

struct SpeedChart: View {
    let history: [NetworkSnapshot]

    var body: some View {
        Chart {
            ForEach(Array(history.enumerated()), id: \.offset) { _, s in
                LineMark(
                    x: .value("时间", s.timestamp),
                    y: .value("下行", s.downloadBytesPerSec),
                    series: .value("方向", "下行")
                )
                .foregroundStyle(.blue)
                LineMark(
                    x: .value("时间", s.timestamp),
                    y: .value("上行", s.uploadBytesPerSec),
                    series: .value("方向", "上行")
                )
                .foregroundStyle(.orange)
            }
        }
        .chartLegend(.hidden)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine()
            }
        }
        .frame(height: 60)
    }
}
