import java.io.*;
import java.nio.charset.StandardCharsets;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;

// Usage: java -cp pdfbox.jar Extract.java <in.pdf> <out.txt>   (pages separated by form feed)
public class Extract {
    public static void main(String[] a) throws Exception {
        try (PDDocument d = PDDocument.load(new File(a[0]));
             Writer w = new OutputStreamWriter(new FileOutputStream(a[1]), StandardCharsets.UTF_8)) {
            PDFTextStripper s = new PDFTextStripper();
            s.setSortByPosition(true);
            for (int p = 1; p <= d.getNumberOfPages(); p++) {
                s.setStartPage(p); s.setEndPage(p);
                w.write(s.getText(d)); w.write('\f');
            }
            System.out.println(a[0] + " pages=" + d.getNumberOfPages());
        }
    }
}
