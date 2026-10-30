compile_responses <- function(tex, bib) {
  # pdfLaTeX via latexmk (responses.tex is hand-written, not Quarto output)
  system2("latexmk", c("-pdf", "-interaction=nonstopmode", shQuote(tex)))
  sub("\\.tex$", ".pdf", tex)
}
