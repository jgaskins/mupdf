require "./spec_helper"
require "file_utils"

describe MuPDF::ImageConverter do
  converter = MuPDF::ImageConverter.new(version: "1.27.1")

  it "converts a PDF to a PNG" do
    converter.convert_to_png(Fixtures.basic_text_path, "output.png", dpi: 150.0)

    File.exists?("output.png").should be_true
    File.size("output.png").should be > 0
  ensure
    File.delete?("output.png")
  end

  it "converts all pages of a PDF to PNGs" do
    pdf_path = Fixtures.sample_report_path
    output_dir = File.tempname("mupdf_spec")
    Dir.mkdir(output_dir)

    paths = converter.convert_to_pngs(pdf_path, output_dir, dpi: 150.0)

    paths.size.should eq 10
    paths.each do |path|
      File.exists?(path).should be_true
      File.size(path).should be > 0
    end
  ensure
    FileUtils.rm_rf(output_dir) if output_dir
  end

  it "converts a range of pages to PNGs" do
    pdf_path = Fixtures.sample_report_path
    output_dir = File.tempname("mupdf_spec")
    Dir.mkdir(output_dir)

    paths = converter.convert_to_pngs(pdf_path, output_dir, pages: 0...3, dpi: 150.0)

    paths.size.should eq 3
    paths.each do |path|
      File.exists?(path).should be_true
      File.size(path).should be > 0
    end
  ensure
    FileUtils.rm_rf(output_dir) if output_dir
  end
end
