// Crea docs/manual-parraos.pdf a partir de docs/manual/manual.html.
// Se ejecuta desde la carpeta del proyecto: swift docs/manual/crear-pdf.swift

import PDFKit
import WebKit

/// Un A4 en puntos. En estilo.css cada página mide lo mismo en píxeles (un píxel son 0,75 puntos).
let pageSize = CGSize(width: 595, height: 842)
let zoom = 0.75

/// Datos de una página que solo sabe el HTML, con las medidas en píxeles.
struct PageInfo: Decodable {
    struct Link: Decodable {
        let address: String
        let x, y, width, height: Double
    }

    let id: String
    let title: String
    /// Dónde acaba el contenido, para avisar si no cabe.
    let bottom: Double
    let links: [Link]
}

/// Espera a que carguen las imágenes y devuelve los datos de cada página.
let script = """
    await Promise.all([...document.images].map(image => image.decode()));
    return JSON.stringify([...document.querySelectorAll('.p')].map(page => {
        const top = page.getBoundingClientRect().top;
        const content = [...page.children].filter(element => !element.classList.contains('pie'));
        return {
            id: page.id,
            title: page.querySelector('h1').innerText.replace(/^\\d+/, '$&. '),
            bottom: Math.max(...content.map(element => element.getBoundingClientRect().bottom - top)),
            links: [...page.querySelectorAll('a')].flatMap(link => [...link.getClientRects()].map(box => (
                { address: link.getAttribute('href'), x: box.left, y: box.top - top, width: box.width, height: box.height }
            )))
        };
    }));
    """

@MainActor
final class ManualMaker: NSObject, WKNavigationDelegate {
    let webView = WKWebView(frame: CGRect(origin: .zero, size: pageSize))
    let html = URL(fileURLWithPath: "docs/manual/manual.html")
    let output = URL(fileURLWithPath: "docs/manual-parraos.pdf")

    func start() {
        webView.navigationDelegate = self
        webView.pageZoom = zoom
        webView.loadFileURL(html, allowingReadAccessTo: html.deletingLastPathComponent())
        // Mantiene el programa abierto hasta que se llama a exit.
        NSApplication.shared.run()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task {
            do {
                try await makePDF()
                exit(0)
            } catch {
                print("No se ha podido crear el PDF: \(error.localizedDescription)")
                exit(1)
            }
        }
    }

    private func makePDF() async throws {
        let json = try await webView.callAsyncJavaScript(script, contentWorld: .page) as? String ?? ""
        let infos = try JSONDecoder().decode([PageInfo].self, from: Data(json.utf8))
        let document = PDFDocument()

        for (index, info) in infos.enumerated() {
            let configuration = WKPDFConfiguration()
            configuration.rect = CGRect(origin: CGPoint(x: 0, y: CGFloat(index) * pageSize.height), size: pageSize)
            let data = try await webView.pdf(configuration: configuration)
            guard let page = PDFDocument(data: data)?.page(at: 0) else { continue }
            document.insert(page, at: index)

            // El pie empieza a unos 40 puntos del final. La portada ocupa la página entera.
            if index > 0, info.bottom * zoom > pageSize.height - 40 {
                print("La página \(index + 1) no cabe: hay que quitarle contenido")
            }
        }

        addLinks(infos, to: document)
        addOutline(infos, to: document)
        document.documentAttributes = [PDFDocumentAttribute.titleAttribute: webView.title ?? ""]
        document.write(to: output)
        print("Creado \(output.relativePath) con \(document.pageCount) páginas")
    }

    /// WebKit no guarda bien los enlaces entre páginas, así que se ponen aquí todos.
    private func addLinks(_ infos: [PageInfo], to document: PDFDocument) {
        for (index, info) in infos.enumerated() {
            guard let page = document.page(at: index) else { continue }
            page.annotations.forEach(page.removeAnnotation)

            for link in info.links {
                // En un PDF la Y crece hacia arriba.
                let bounds = CGRect(
                    x: link.x * zoom, y: pageSize.height - (link.y + link.height) * zoom,
                    width: link.width * zoom, height: link.height * zoom
                )
                let annotation = PDFAnnotation(bounds: bounds, forType: .link, withProperties: nil)
                if !link.address.hasPrefix("#") {
                    annotation.url = URL(string: link.address)
                } else if let target = infos.firstIndex(where: { "#" + $0.id == link.address }) {
                    annotation.destination = top(of: target, in: document)
                } else {
                    print("El enlace \(link.address) de la página \(index + 1) no lleva a ningún sitio")
                }
                page.addAnnotation(annotation)
            }
        }
    }

    /// Índice que se ve en la barra lateral de Vista Previa.
    private func addOutline(_ infos: [PageInfo], to document: PDFDocument) {
        let outline = PDFOutline()
        for (index, info) in infos.enumerated() {
            let item = PDFOutline()
            item.label = info.title
            item.destination = top(of: index, in: document)
            outline.insertChild(item, at: index)
        }
        document.outlineRoot = outline
    }

    private func top(of index: Int, in document: PDFDocument) -> PDFDestination? {
        document.page(at: index).map { PDFDestination(page: $0, at: CGPoint(x: 0, y: pageSize.height)) }
    }
}

MainActor.assumeIsolated {
    ManualMaker().start()
}
