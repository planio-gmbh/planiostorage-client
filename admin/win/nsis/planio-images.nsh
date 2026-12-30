; The images of the installer pages. They are in branding/win, and this file
; finds them from its own place in the source tree.
;
; Each .bmp is a rendering of the .svg next to it, at twice the size. NSIS
; fits it to its place on the page, and it stays sharp on a display that
; Windows scales up.

!define PLANIO_IMAGES "${__FILEDIR__}\..\..\..\branding\win"

; top right of the inner pages, 150 x 57
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "${PLANIO_IMAGES}\page_header.bmp"
!define MUI_HEADERIMAGE_BITMAP_STRETCH FitControl

; left side of the first and the last page, 164 x 314
!define MUI_WELCOMEFINISHPAGE_BITMAP "${PLANIO_IMAGES}\welcome.bmp"
!define MUI_WELCOMEFINISHPAGE_BITMAP_STRETCH FitControl
