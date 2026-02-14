@[Link("mupdf")]
@[Link("mupdf-third")]
lib LibMuPDF
  alias FzContext = Void*
  alias FzDocument = Void*
  alias FzPage = Void*
  alias FzPixmap = Void*
  alias FzColorspace = Void*

  fun fz_new_context = fz_new_context_imp(alloc : Void*, locks : Void*, max_store : LibC::SizeT, version : LibC::Char*) : FzContext
  fun fz_drop_context = fz_drop_context(ctx : FzContext) : Void

  fun fz_register_document_handlers = fz_register_document_handlers(ctx : FzContext) : Void
  fun fz_open_document = fz_open_document(ctx : FzContext, filename : LibC::Char*) : FzDocument
  fun fz_drop_document = fz_drop_document(ctx : FzContext, doc : FzDocument) : Void
  fun fz_count_pages = fz_count_pages(ctx : FzContext, doc : FzDocument) : LibC::Int

  fun fz_load_page = fz_load_page(ctx : FzContext, doc : FzDocument, number : LibC::Int) : FzPage
  fun fz_drop_page = fz_drop_page(ctx : FzContext, page : FzPage) : Void

  fun fz_device_rgb = fz_device_rgb(ctx : FzContext) : FzColorspace
  fun fz_new_pixmap_from_page = fz_new_pixmap_from_page(
    ctx : FzContext,
    page : FzPage,
    ctm : FzMatrix,
    cs : FzColorspace,
    alpha : LibC::Int,
  ) : FzPixmap
  fun fz_drop_pixmap = fz_drop_pixmap(ctx : FzContext, pix : FzPixmap) : Void

  fun fz_save_pixmap_as_png = fz_save_pixmap_as_png(
    ctx : FzContext,
    pix : FzPixmap,
    filename : LibC::Char*,
  ) : Void

  fun fz_pixmap_samples = fz_pixmap_samples(ctx : FzContext, pix : FzPixmap) : UInt8*
  fun fz_pixmap_width = fz_pixmap_width(ctx : FzContext, pix : FzPixmap) : LibC::Int
  fun fz_pixmap_height = fz_pixmap_height(ctx : FzContext, pix : FzPixmap) : LibC::Int

  struct FzMatrix
    a, b, c, d, e, f : Float32
  end
end
