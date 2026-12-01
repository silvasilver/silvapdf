//! The SilvaPDF start-screen banner (`assets/app-icon/silvapdf-banner.jpg`, made by
//! `packaging/silvapdf-banner.py`): the logo and "Silva PDF" over a birch forest. The JPEG decodes once into a
//! texture kept in the context's memory.

use craft::ui::contract::Show as _;
use craft::ui::display::Text;

const BANNER_JPG: &[u8] = include_bytes!("../../../assets/app-icon/silvapdf-banner.jpg");
/// The banner's width over its height (1920 × 720).
const ASPECT: f32 = 1920.0 / 720.0;
/// The widest the banner is drawn, in points; wider windows centre it.
const MAX_WIDTH: f32 = 1100.0;

fn banner_image() -> egui::ColorImage {
    match craft_image_codecs::decode(BANNER_JPG) {
        Ok(img) => egui::ColorImage::from_rgba_unmultiplied([img.width() as usize, img.height() as usize], &img.to_rgba8()),
        Err(_) => egui::ColorImage::filled([1, 1], egui::Color32::TRANSPARENT),
    }
}

fn banner_texture(ctx: &egui::Context) -> egui::TextureHandle {
    let id = egui::Id::unique("silvapdf-banner");
    if let Some(t) = ctx.data(|d| d.get_temp::<egui::TextureHandle>(id)) {
        return t;
    }
    let t = ctx.load_texture("silvapdf-banner", banner_image(), egui::TextureOptions::LINEAR);
    ctx.data_mut(|d| d.insert_temp(id, t.clone()));
    t
}

/// The start screen's hero, centred: the banner with rounded corners, then `tagline` under it.
pub(crate) fn hero(ui: &mut egui::Ui, tagline: &str) {
    let width = ui.available_width().min(MAX_WIDTH);
    let texture = banner_texture(ui.ctx());
    ui.vertical_centered(|ui| {
        let _ = ui.add(egui::Image::new(&texture).fit_to_exact_size(egui::vec2(width, width / ASPECT)).corner_radius(14).alt_text("Silva PDF"));
        ui.add_space(6.0);
        let _ = Text::new(tagline.to_string()).show(ui);
        ui.add_space(4.0);
    });
}
