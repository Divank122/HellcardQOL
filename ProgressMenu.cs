using System;
using System.IO;
using System.Text;
using System.Globalization;

// Add four standard GUIButtons to the native options frame using the game's
// own Back button as the style template for each interface size.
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

    static void Button(BinaryWriter writer, byte[] frame, int template, int id,
                       string name, string caption, float x, float y, float width) {
        int size = BitConverter.ToInt32(frame, template);
        int oldCaption = BitConverter.ToInt32(frame, template + 29);
        int tail = template + 34 + oldCaption;
        writer.Write(new byte[] { 0x63, 0x55, 0x67, 1 }); // top-level frame object
        WriteString(writer, "GUIButton");
        writer.Write(0x514f0000 + id); // unique object reference inside this frame
        WriteString(writer, name);
        writer.Write(size - oldCaption + Encoding.UTF8.GetByteCount(caption));
        writer.Write((byte)4);
        writer.Write(x);
        writer.Write(y);
        writer.Write(0f);
        writer.Write(width);
        writer.Write(40f);
        writer.Write(id);
        WriteString(writer, caption);
        writer.Write((byte)0); // literal text, not a localization key
        writer.Write(frame, tail, template + 4 + size - tail);
    }

    internal static byte[] Build(byte[] frame) {
        int first = Find(frame, "GUISpriteWidget") - 8;
        int insert = Find(frame, "BodGUIFrameParam") - 8;
        int template = Find(frame, "Back") + "Back".Length;
        int bottom = Find(frame, "Bottom") + "Bottom".Length;
        float width = BitConverter.ToSingle(frame, bottom + 17);
        float footerY = BitConverter.ToSingle(frame, bottom + 9) + BitConverter.ToSingle(frame, template + 9);
        if (BitConverter.ToInt32(frame, first - 4) != 8 ||
            BitConverter.ToInt32(frame, first) != 0x01675563 ||
            BitConverter.ToInt32(frame, insert) != 0x01675563 ||
            BitConverter.ToInt32(frame, template + 29) != 4)
            throw new InvalidDataException("无法识别游戏设置菜单布局。");
        bool chinese = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh";
        string[] captions = chinese
            ? new[] { "苦痛等级解锁  ×1", "苦痛选项奖励  ×1", "职业解锁经验  ×1" }
            : new[] { "Torment levels  ×1", "Torment option rewards  ×1", "Class unlock XP  ×1" };
        string[] names = { "QolLevel", "QolReward", "QolXp" };
        using (var stream = new MemoryStream())
        using (var writer = new BinaryWriter(stream)) {
            // Center the two footer controls as a pair in the normal and large layouts.
            Buffer.BlockCopy(BitConverter.GetBytes(width / 2 + 6f), 0, frame, template + 5, 4);
            writer.Write(frame, 0, first - 4);
            writer.Write(12);
            writer.Write(frame, first, insert - first);
            Button(writer, frame, template, 120, "QolMenu", "QOL", width / 2 - 206f, footerY, 200f);
            for (int i = 0; i < names.Length; i++)
                Button(writer, frame, template, 121 + i, names[i], captions[i],
                       8192f + 36f, 190f + i * 78f, width - 72f);
            writer.Write(frame, insert, frame.Length - insert);
            return stream.ToArray();
        }
    }
}
