extends SceneTree
func _initialize():
    var f=FileAccess.open("res://../web/Engine-licenses.txt",FileAccess.WRITE)
    f.store_line(Engine.get_license_text())
    for info in Engine.get_copyright_info():
        f.store_line(str(info.name))
        for part in info.parts:
            for credit in part.copyright:f.store_line(str(credit))
            f.store_line(str(part.license))
    var texts=Engine.get_license_info()
    for id in texts:
        f.store_line(id)
        f.store_line(texts[id])
    f.close()
    quit()
