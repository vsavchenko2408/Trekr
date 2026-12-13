import SwiftUI
import Foundation
import UIKit
import CoreLocation
import MapKit

/// Карта з треком. MKMapView, бо SwiftUI-карта з лініями є лише з iOS 17.
struct RouteMapView: UIViewRepresentable {
    let id: UUID
    let coordinates: [CLLocationCoordinate2D]
    let color: UIColor

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsCompass = true
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        // Перемальовуємо трек лише коли він справді змінився
        guard context.coordinator.shownID != id, coordinates.count > 1 else { return }
        context.coordinator.shownID = id
        context.coordinator.color = color

        map.removeOverlays(map.overlays)
        map.removeAnnotations(map.annotations)

        let line = MKPolyline(coordinates: coordinates, count: coordinates.count)
        map.addOverlay(line)
        map.setVisibleMapRect(
            line.boundingMapRect,
            edgePadding: UIEdgeInsets(top: 30, left: 30, bottom: 30, right: 30),
            animated: false
        )

        let start = MKPointAnnotation()
        start.coordinate = coordinates[0]
        start.title = "Старт"
        let finish = MKPointAnnotation()
        finish.coordinate = coordinates[coordinates.count - 1]
        finish.title = "Фініш"
        map.addAnnotations([start, finish])
    }

    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {
        var shownID: UUID?
        var color: UIColor = .systemOrange

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let line = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: line)
                renderer.strokeColor = color
                renderer.lineWidth = 4
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
