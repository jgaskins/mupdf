require "./lib_mupdf"

module MuPDF
  VERSION = "0.1.0"

  class Error < ::Exception
  end

  class ImageConverter
    # PDF defaults to 72 DPI
    private PDF_DEFAULT_DPI = 72_f64

    @@version : String? = nil
    @@version_mutex = Mutex.new

    def self.version : String
      @@version_mutex.synchronize { @@version ||= detect_version }
    end

    private def self.detect_version : String
      r, w = IO.pipe
      saved_stderr = STDERR.dup
      begin
        STDERR.reopen(w)
        LibMuPDF.fz_new_context(nil, nil, 256 * 1024 * 1024, "version_detection_probe")
        STDERR.flush
      ensure
        STDERR.reopen(saved_stderr)
        saved_stderr.close
        w.close
      end

      output = r.gets_to_end
      r.close

      if match = output.match(/and library \(([^)]+)\) versions/)
        match[1]
      else
        raise Error.new("Could not detect MuPDF library version")
      end
    end

    def initialize(version : String = self.class.version)
      @context = LibMuPDF.fz_new_context(nil, nil, 256 * 1024 * 1024, version)
      raise Error.new("Failed to create MuPDF context") if @context.null?
      LibMuPDF.fz_register_document_handlers(@context)
    end

    def page_count(pdf_path : String) : Int32
      doc = LibMuPDF.fz_open_document(@context, pdf_path)
      raise Error.new("Failed to open PDF") if doc.null?

      begin
        LibMuPDF.fz_count_pages(@context, doc)
      ensure
        LibMuPDF.fz_drop_document(@context, doc)
      end
    end

    # Convert all `pages` in the PDF document at `pdf_path` to images in the directory at `output_path`.
    #
    # ```
    # FileUtils.mkdir_p "pdf_images"
    #
    # # Convert all pages
    # MuPDF.convert_pages "doc.pdf", "pdf_images"
    #
    # # Convert the first 10 pages
    # MuPDF.convert_pages "doc.pdf", "pdf_images", pages: 0...10
    # ```
    def convert_to_pngs(
      pdf_path : String | Path,
      output_path : String | Path,
      pages : Range(Int32?, Int32?) = ..,
      dpi : Float32 = 150.0,
    ) : Array(String)
      doc = LibMuPDF.fz_open_document(@context, pdf_path.to_s)
      raise Error.new("Failed to open PDF") if doc.null?

      scale = dpi / PDF_DEFAULT_DPI
      matrix = LibMuPDF::FzMatrix.new(
        a: scale, b: 0.0, c: 0.0,
        d: scale, e: 0.0, f: 0.0,
      )
      cs = LibMuPDF.fz_device_rgb(@context)
      paths = [] of String

      begin
        page_count = LibMuPDF.fz_count_pages(@context, doc)
        first = pages.begin || 0
        last = pages.end || (page_count - 1)
        last -= 1 if pages.exclusive?

        first.upto(last) do |i|
          page = LibMuPDF.fz_load_page(@context, doc, i)

          begin
            pixmap = LibMuPDF.fz_new_pixmap_from_page(@context, page, matrix, cs, 0)

            begin
              page_path = File.join(output_path.to_s, "page_#{i}.png")
              LibMuPDF.fz_save_pixmap_as_png(@context, pixmap, page_path)
              paths << page_path
            ensure
              LibMuPDF.fz_drop_pixmap(@context, pixmap)
            end
          ensure
            LibMuPDF.fz_drop_page(@context, page)
          end
        end
      ensure
        LibMuPDF.fz_drop_document(@context, doc)
      end

      paths
    end

    def convert_to_png(
      pdf_path : String,
      output_path : String,
      page page_num : Int32 = 0,
      dpi : Float32 = 150.0,
    )
      doc = LibMuPDF.fz_open_document(@context, pdf_path)
      raise Error.new("Failed to open PDF") if doc.null?

      begin
        page_count = LibMuPDF.fz_count_pages(@context, doc)
        raise Error.new("Invalid page number") if page_num >= page_count

        page = LibMuPDF.fz_load_page(@context, doc, page_num)

        begin
          scale = dpi / PDF_DEFAULT_DPI
          matrix = LibMuPDF::FzMatrix.new(
            a: scale, b: 0.0, c: 0.0,
            d: scale, e: 0.0, f: 0.0,
          )

          # Render page to pixmap (RGB, no alpha)
          cs = LibMuPDF.fz_device_rgb(@context)
          pixmap = LibMuPDF.fz_new_pixmap_from_page(@context, page, matrix, cs, 0)

          begin
            LibMuPDF.fz_save_pixmap_as_png(@context, pixmap, output_path)
          ensure
            LibMuPDF.fz_drop_pixmap(@context, pixmap)
          end
        ensure
          LibMuPDF.fz_drop_page(@context, page)
        end
      ensure
        LibMuPDF.fz_drop_document(@context, doc)
      end
    end

    def get_image_data(
      pdf_path : String,
      page_num : Int32 = 0,
      dpi : Float32 = 150.0,
    ) : Bytes
      doc = LibMuPDF.fz_open_document(@context, pdf_path)
      raise Error.new("Failed to open PDF") if doc.null?

      begin
        page = LibMuPDF.fz_load_page(@context, doc, page_num)

        begin
          scale = dpi / PDF_DEFAULT_DPI
          matrix = LibMuPDF::FzMatrix.new(
            a: scale, b: 0.0, c: 0.0,
            d: scale, e: 0.0, f: 0.0,
          )

          cs = LibMuPDF.fz_device_rgb(@context)
          pixmap = LibMuPDF.fz_new_pixmap_from_page(@context, page, matrix, cs, 0)

          begin
            width = LibMuPDF.fz_pixmap_width(@context, pixmap)
            height = LibMuPDF.fz_pixmap_height(@context, pixmap)
            samples = LibMuPDF.fz_pixmap_samples(@context, pixmap)

            # Copy pixel data (RGB format, 3 bytes per pixel)
            size = width * height * 3
            Bytes.new(samples, size).clone
          ensure
            LibMuPDF.fz_drop_pixmap(@context, pixmap)
          end
        ensure
          LibMuPDF.fz_drop_page(@context, page)
        end
      ensure
        LibMuPDF.fz_drop_document(@context, doc)
      end
    end

    def finalize
      LibMuPDF.fz_drop_context(@context) unless @context.null?
    end
  end
end
