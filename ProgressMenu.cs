using System;
using System.IO;
using System.Text;
using System.Globalization;

// Reuse the stock Back button, camera label and sensitivity slider for both UI sizes.
internal static class ProgressMenu {
    static int Find(byte[] data, string name) {
        byte[] key = Encoding.ASCII.GetBytes(name);
        for (int i = 4; i + key.Length <= data.Length; i++) {
            if (data[i] != key[0] || BitConverter.ToInt32(data, i - 4) != key.Length) continue;
            int j = 1;
            while (j < key.Length && data[i + j] == key[j]) j++;
            if (j == key.Length) return i;
        }
        throw new InvalidDataException("设置菜单缺少控件 " + name);
    }

    static void WriteString(BinaryWriter writer, string value) {
        byte[] bytes = Encoding.UTF8.GetBytes(value);
        writer.Write(bytes.Length);
        writer.Write(bytes);
    }

    static void WriteWidget(BinaryWriter writer, byte[] frame, string type, int template, int id,
                            string name, string caption, float x, float y, float width) {
        int size = BitConverter.ToInt32(frame, template);
        int oldCaption = BitConverter.ToInt32(frame, template + 29);
        int tail = template + 34 + oldCaption;
        writer.Write(new byte[] { 0x63, 0x55, 0x67, 1 }); // top-level frame object
        WriteString(writer, type);
        writer.Write(0x514f0000 + id); // unique object reference inside this frame
        WriteString(writer, name);
        writer.Write(size - oldCaption + Encoding.UTF8.GetByteCount(caption));
        writer.Write((byte)4);
        writer.Write(x);
        writer.Write(y);
        writer.Write(0f);
        writer.Write(width);
        writer.Write(BitConverter.ToSingle(frame, template + 21));
        writer.Write(id);
        WriteString(writer, caption);
        writer.Write((byte)0); // literal text, not a localization key
        writer.Write(frame, tail, template + 4 + size - tail);
    }

    internal static byte[] Build(byte[] frame) {
        int first = Find(frame, "GUISpriteWidget") - 8;
        int insert = Find(frame, "BodGUIFrameParam") - 8;
        int template = Find(frame, "Back") + "Back".Length;
        int slider = Find(frame, "CameraSensitivity") + "CameraSensitivity".Length;
        int heading = Find(frame, "Camera separator") + "Camera separator".Length;
        int label = Find(frame, "CameraSensitivityLabel") + "CameraSensitivityLabel".Length;
        int bottom = Find(frame, "Bottom") + "Bottom".Length;
        float width = BitConverter.ToSingle(frame, bottom + 17);
        float footerY = BitConverter.ToSingle(frame, bottom + 9) + BitConverter.ToSingle(frame, template + 9);
        if (BitConverter.ToInt32(frame, first - 4) != 8 ||
            BitConverter.ToInt32(frame, first) != 0x01675563 ||
            BitConverter.ToInt32(frame, insert) != 0x01675563 ||
            BitConverter.ToInt32(frame, template + 29) != 4 ||
            BitConverter.ToInt32(frame, slider + 29) != 0 ||
            BitConverter.ToInt32(frame, slider + 59) != 81 ||
            BitConverter.ToInt32(frame, slider + 63) != 30)
            throw new InvalidDataException("无法识别游戏设置菜单布局。");
        bool chinese = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh";
        string[] captions = chinese
            ? new[] { "苦痛等级解锁速度  ×1", "苦痛选项解锁速度  ×1", "职业经验解锁速度  ×1" }
            : new[] { "Torment level unlock rate  ×1", "Torment option unlock rate  ×1", "Class unlock XP rate  ×1" };
        string[] names = { "QolLevel", "QolReward", "QolXp" };
        using (var stream = new MemoryStream())
        using (var writer = new BinaryWriter(stream)) {
            // Center the two footer controls as a pair in the normal and large layouts.
            Buffer.BlockCopy(BitConverter.GetBytes(width / 2 + 6f), 0, frame, template + 5, 4);
            writer.Write(frame, 0, first - 4);
            writer.Write(16);
            writer.Write(frame, first, insert - first);
            WriteWidget(writer, frame, "GUIButton", template, 120, "QolMenu", "QOL", width / 2 - 206f, footerY, 200f);
            WriteWidget(writer, frame, "GUISeparator", heading, 127, "QolHeading",
                        chinese ? "内容解锁速度倍率调整" : "Content Unlock Rates",
                        8192f + BitConverter.ToSingle(frame, heading + 5), 135f,
                        BitConverter.ToSingle(frame, heading + 17));
            // The stock controls are already in the output stream. Change only
            // the template used for subsequent copies (six stops, initial index zero).
            Buffer.BlockCopy(BitConverter.GetBytes(6), 0, frame, slider + 59, 4);
            Buffer.BlockCopy(BitConverter.GetBytes(0), 0, frame, slider + 63, 4);
            for (int i = 0; i < names.Length; i++) {
                float y = 180f + 116f * i;
                WriteWidget(writer, frame, "GUITextWidget", label, 124 + i, names[i] + "Label",
                            captions[i], 8192f + 60f, y, width - 120f);
                WriteWidget(writer, frame, "GUISlider", slider, 121 + i, names[i],
                            "", 8192f + 60f, y + 42f, width - 120f);
            }
            writer.Write(frame, insert, frame.Length - insert);
            return stream.ToArray();
        }
    }
}
