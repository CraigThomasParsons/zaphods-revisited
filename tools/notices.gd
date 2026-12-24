extends SceneTree

func _initialize():
	print(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		print("\n", component.name)
		for part in component.parts:
			print("\n".join(part.copyright), "\n", part.license)
	var licenses := Engine.get_license_info()
	for title in licenses:
		print("\n", title, "\n", licenses[title])
	quit()
