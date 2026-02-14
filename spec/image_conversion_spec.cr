require "./spec_helper"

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
    count = converter.page_count(pdf_path)
    output_files = [] of String

    count.should eq 10

    count.times do |i|
      output_path = "output_page_#{i}.png"
      output_files << output_path
      converter.convert_to_png(pdf_path, output_path, page_num: i, dpi: 150.0)
    end

    output_files.each do |path|
      File.exists?(path).should be_true
      File.size(path).should be > 0
    end
  ensure
    if output_files
      output_files.each &->File.delete?(String)
    end
  end
end
