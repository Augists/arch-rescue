import gi,sys
gi.require_version('Gtk','3.0')
from gi.repository import Gtk
w=Gtk.Dialog(title='CachyOS 救援 · 设置恢复密码')
w.set_keep_above(True)
w.set_position(Gtk.WindowPosition.CENTER)
w.add_button('取消',Gtk.ResponseType.CANCEL)
w.add_button('添加到两个仓库',Gtk.ResponseType.OK)
w.set_default_response(Gtk.ResponseType.OK)
box=w.get_content_area()
box.set_border_width(20)
box.set_spacing(12)
box.add(Gtk.Label(label='U 盘和 NAS 均可用此密码恢复。建议使用几个无关词组成的长口令。'))
fields=[]
for title in ['输入自选恢复密码','再输入一次']:
    e=Gtk.Entry()
    e.set_visibility(False)
    e.set_input_purpose(Gtk.InputPurpose.PASSWORD)
    e.set_placeholder_text(title)
    fields.append(e)
    box.add(e)
fields[0].connect('activate',lambda _:fields[1].grab_focus())
fields[1].set_activates_default(True)
msg=Gtk.Label(label='这不是系统登录密码。请勿在聊天中发送密码。')
box.add(msg)
w.show_all()
while w.run()==Gtk.ResponseType.OK:
    a,b=[e.get_text() for e in fields]
    if a and a==b and a==a.strip() and '\n' not in a and '\r' not in a:
        sys.stdout.buffer.write(a.encode())
        sys.exit(0)
    msg.set_text('请确保两次输入一致、非空，且首尾没有空格。')
sys.exit(1)
